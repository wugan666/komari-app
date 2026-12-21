import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/komari_client.dart';
import '../models/instance.dart';
import '../native/background.dart';
import '../native/native_bridge.dart';
import '../native/push.dart';
import 'providers.dart';

class InstancesState {
  const InstancesState({required this.list, required this.selectedId, this.revision = 0, this.relogin});

  final List<Instance> list;
  final String? selectedId;

  /// 凭据变化时递增，用来重建客户端
  final int revision;

  /// 会话失效且无法自动重新登录时，需要用户重新登录的实例
  final Instance? relogin;

  Instance? get selected {
    for (final i in list) {
      if (i.id == selectedId) return i;
    }
    return null;
  }

  InstancesState copyWith({
    List<Instance>? list,
    String? selectedId,
    int? revision,
    Instance? relogin,
    bool clearRelogin = false,
  }) => InstancesState(
    list: list ?? this.list,
    selectedId: selectedId ?? this.selectedId,
    revision: revision ?? this.revision,
    relogin: clearRelogin ? null : (relogin ?? this.relogin),
  );
}

final instancesProvider = NotifierProvider<InstancesNotifier, InstancesState>(InstancesNotifier.new);

class InstancesNotifier extends Notifier<InstancesState> {
  bool _relogging = false;

  /// Panels whose re-login the user backed out of: no prompt (nor silent
  /// attempt, which would hammer the login) until this passes.
  final _quietUntil = <String, DateTime>{};

  @override
  InstancesState build() {
    final repo = ref.watch(repositoryProvider);
    return InstancesState(list: List.unmodifiable(repo.instances), selectedId: repo.selectedId);
  }

  String? credentialOf(String id) => ref.read(repositoryProvider).credential(id);
  String? passwordOf(String id) => ref.read(repositoryProvider).password(id);

  KomariClient clientFor(Instance instance) => KomariClient(instance: instance, credential: credentialOf(instance.id));

  Future<void> _persist(List<Instance> list, String? selectedId, {bool bump = false}) async {
    final repo = ref.read(repositoryProvider);
    repo.instances = list;
    repo.selectedId = selectedId;
    await repo.saveList();
    state = state.copyWith(
      list: List.unmodifiable(list),
      selectedId: selectedId,
      revision: bump ? state.revision + 1 : state.revision,
    );
    unawaited(NativeBridge.syncInstances(repo));
  }

  Future<void> select(String id) {
    state = state.copyWith(clearRelogin: true);
    return _persist(state.list, id);
  }

  /// 新增或更新（按 id），并切换到它
  Future<void> save(Instance instance, {String? credential, String? password}) async {
    final repo = ref.read(repositoryProvider);
    await repo.setCredential(instance.id, credential);
    await repo.setPassword(instance.id, password);
    final list = [...state.list];
    final index = list.indexWhere((i) => i.id == instance.id);
    if (index >= 0) {
      list[index] = instance;
    } else {
      list.add(instance);
    }
    _quietUntil.remove(instance.id);
    state = state.copyWith(clearRelogin: true);
    await _persist(list, instance.id, bump: true);
    // Android 13+ drops a panel's alerts until the app may post them.
    if (index < 0 && instance.notify) unawaited(BackgroundService.ensurePermission());
  }

  Future<void> update(Instance instance) async {
    final list = [for (final i in state.list) i.id == instance.id ? instance : i];
    await _persist(list, state.selectedId);
  }

  Future<void> delete(String id) async {
    final repo = ref.read(repositoryProvider);
    final instance = state.list.where((i) => i.id == id).firstOrNull;
    if (instance != null) {
      final client = clientFor(instance);
      // The device leaves the panel's push list while the login still works.
      unawaited(PushService.unregister(client).whenComplete(client.logout));
    }
    _quietUntil.remove(id);
    await repo.removeSecrets(id);
    final list = state.list.where((i) => i.id != id).toList();
    final selected = state.selectedId == id ? (list.isEmpty ? null : list.first.id) : state.selectedId;
    await _persist(list, selected, bump: true);
    if (list.isEmpty) unawaited(NativeBridge.clearSummary());
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = [...state.list];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, item);
    await _persist(list, state.selectedId);
  }

  /// The re-login page closed without signing in.
  void dismissRelogin() {
    final instance = state.relogin ?? state.selected;
    if (instance != null) _quietUntil[instance.id] = DateTime.now().add(const Duration(minutes: 10));
    state = state.copyWith(clearRelogin: true);
  }

  /// 会话失效：记住了密码就静默重新登录，否则请用户重新登录
  Future<void> handleUnauthorized() async {
    final instance = state.selected;
    if (instance == null || _relogging || state.relogin != null) return;
    final quiet = _quietUntil[instance.id];
    if (quiet != null && DateTime.now().isBefore(quiet)) return;
    final password = passwordOf(instance.id);
    final base = KomariClient.normalizeBaseUrl(instance.baseUrl);
    if (instance.authMode != AuthMode.password || password == null || base == null) {
      state = state.copyWith(relogin: instance);
      return;
    }
    _relogging = true;
    try {
      final token = await KomariClient.login(baseUri: base, username: instance.username, password: password);
      await ref.read(repositoryProvider).setCredential(instance.id, token);
      state = state.copyWith(revision: state.revision + 1);
      unawaited(NativeBridge.syncInstances(ref.read(repositoryProvider)));
    } catch (_) {
      state = state.copyWith(relogin: instance);
    } finally {
      _relogging = false;
    }
  }
}

/// 当前实例的客户端；没有实例时为 null。
///
/// Rebuilt only when what a request depends on changes: another panel, its
/// address, how it signs in, or new credentials (revision). Renaming it or
/// turning its alerts on keeps the client, and so the live data and history.
final clientProvider = Provider<KomariClient?>((ref) {
  final key = ref.watch(
    instancesProvider.select((s) {
      final i = s.selected;
      return i == null ? null : (i.id, i.baseUrl, i.authMode, i.username, s.revision);
    }),
  );
  if (key == null) return null;
  final instance = ref.read(instancesProvider).selected!;
  return KomariClient(instance: instance, credential: ref.read(repositoryProvider).credential(instance.id));
});

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../api/komari_client.dart';
import '../../api/komari_exception.dart';
import '../../util/dates.dart';
import '../../util/json.dart';

/// admin:exec 的 results 元素与 admin:getTaskResultsByTaskId 的 TaskResult（client_info 等其余字段忽略）。
class ExecTaskResult {
  ExecTaskResult(this.json);

  final Map<String, dynamic> json;

  String? get taskId => asString(json['task_id']);
  String? get client => asString(json['client']);
  String get output => asString(json['result']) ?? '';
  int? get exitCode => asInt(json['exit_code']);
  DateTime? get finishedAt => parseKomariDate(json['finished_at']);
  bool get isFinished => (asString(json['finished_at']) ?? '').isNotEmpty;
}

enum ExecResultPhase { running, timedOut, stopped, finished }

/// 下发命令的结果
enum ExecRunOutcome { started, twoFactorRequired, twoFactorInvalid, failed }

/// 批量执行命令：admin:exec 下发并同步等待几秒；未全部完成时每 2 秒轮询
/// admin:getTaskResultsByTaskId，直到所有节点返回结果、到达超时时间或用户停止。移植自 ExecView.swift 的 ExecModel。
class ExecController extends ChangeNotifier {
  ExecController(this.client);

  final KomariClient client;

  static const timeoutOptions = [30, 60, 120, 300, 600];

  /// admin:exec 的同步等待秒数：命令很快结束时一次请求就拿到结果，较慢的交给轮询。
  static const _syncWaitSeconds = 8;

  /// 同步结果的单节点输出上限（主控截断并注明总长度）
  static const _maxOutputBytes = 512 * 1024;

  final Set<String> selected = {};
  int timeout = 60;
  final Set<String> expanded = {};

  bool running = false;
  bool polling = false;
  String? taskId;
  List<String> targets = const [];
  final Map<String, ExecTaskResult> results = {};
  final Set<String> timedOut = {};

  /// 轮询多次失败或主控没有返回任务 ID 时的错误
  void Function(Object error)? onError;

  int _generation = 0;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }

  int get finishedCount => targets.where((t) => results[t]?.isFinished == true).length;

  bool get _allFinished => targets.isNotEmpty && targets.every((t) => results[t]?.isFinished == true);

  ExecResultPhase phaseOf(String uuid) {
    if (results[uuid]?.isFinished == true) return ExecResultPhase.finished;
    if (timedOut.contains(uuid)) return ExecResultPhase.timedOut;
    if (running || polling) return ExecResultPhase.running;
    return ExecResultPhase.stopped;
  }

  void toggle(String uuid) {
    if (!selected.remove(uuid)) selected.add(uuid);
    _notify();
  }

  void selectAll(Iterable<String> uuids) {
    selected.addAll(uuids);
    _notify();
  }

  void deselectAll() {
    selected.clear();
    _notify();
  }

  void setTimeout(int seconds) {
    timeout = seconds;
    _notify();
  }

  void toggleExpanded(String uuid) {
    if (!expanded.remove(uuid)) expanded.add(uuid);
    _notify();
  }

  /// 下发命令。clients 按节点列表顺序排好；命令原样发送（与 Web 面板一致，不裁剪空白）。
  Future<(ExecRunOutcome, Object?)> run(String command, List<String> clients, {String? twoFactorCode}) async {
    if (running || clients.isEmpty || command.trim().isEmpty) return (ExecRunOutcome.failed, null);
    stopPolling();
    final current = ++_generation;
    running = true;
    targets = [...clients];
    results.clear();
    timedOut.clear();
    taskId = null;
    expanded
      ..clear()
      ..addAll(clients);
    _notify();

    final wait = timeout < _syncWaitSeconds ? timeout : _syncWaitSeconds;
    final params = <String, dynamic>{
      'command': command,
      'clients': clients,
      'wait_seconds': wait,
      'max_output_bytes': _maxOutputBytes,
    };
    if (twoFactorCode != null && twoFactorCode.isNotEmpty) params['2fa_code'] = twoFactorCode;
    final deadline = DateTime.now().add(Duration(seconds: timeout));

    try {
      final response = asMap(await client.call('admin:exec', params, Duration(seconds: wait + 25)));
      if (current != _generation) return (ExecRunOutcome.started, null);
      final id = asString(response['task_id']);
      taskId = id;
      _apply(asList(response['results']));
      if (_allFinished) return (ExecRunOutcome.started, null);
      if (id == null || id.isEmpty) return (ExecRunOutcome.started, const ExecMissingTaskId());
      _startPolling(id, deadline, current);
      return (ExecRunOutcome.started, null);
    } catch (e) {
      if (current != _generation) return (ExecRunOutcome.failed, null);
      targets = const [];
      expanded.clear();
      if (e is KomariException && e.isPermissionDenied) {
        final lower = e.message.toLowerCase();
        if (lower.contains('2fa code is required')) return (ExecRunOutcome.twoFactorRequired, e);
        if (lower.contains('invalid 2fa code')) return (ExecRunOutcome.twoFactorInvalid, e);
      }
      return (ExecRunOutcome.failed, e);
    } finally {
      if (current == _generation) {
        running = false;
        _notify();
      }
    }
  }

  void stopPolling() {
    if (!polling) return;
    _generation++;
    polling = false;
    _notify();
  }

  void _apply(List<dynamic> list) {
    for (final item in list) {
      final result = ExecTaskResult(asMap(item));
      final uuid = result.client;
      if (uuid == null || uuid.isEmpty) continue;
      results[uuid] = result;
      if (!targets.contains(uuid)) targets = [...targets, uuid];
    }
  }

  void _markTimedOut() {
    for (final uuid in targets) {
      if (results[uuid]?.isFinished != true) timedOut.add(uuid);
    }
  }

  void _startPolling(String id, DateTime deadline, int current) {
    polling = true;
    _notify();
    unawaited(() async {
      var failures = 0;
      while (true) {
        await Future<void>.delayed(const Duration(seconds: 2));
        if (current != _generation || _disposed) return;
        try {
          final list = asList(await client.call(
            'admin:getTaskResultsByTaskId',
            {'task_id': id},
            const Duration(seconds: 20),
          ));
          if (current != _generation || _disposed) return;
          failures = 0;
          _apply(list);
          if (_allFinished) {
            polling = false;
            _notify();
            return;
          }
          _notify();
        } catch (e) {
          if (current != _generation || _disposed) return;
          failures++;
          if (failures >= 3) {
            polling = false;
            _notify();
            onError?.call(e);
            return;
          }
        }
        if (!DateTime.now().isBefore(deadline)) {
          _markTimedOut();
          polling = false;
          _notify();
          return;
        }
      }
    }());
  }
}

/// 主控没有返回任务 ID
class ExecMissingTaskId implements Exception {
  const ExecMissingTaskId();
}

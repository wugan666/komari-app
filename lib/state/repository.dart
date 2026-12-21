import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/instance.dart';

/// 实例列表存 SharedPreferences；凭据（session_token / API Key / 记住的密码）存安全存储。
/// 启动时一次性读入内存，之后同步读取。
class InstanceRepository {
  InstanceRepository._(this.prefs, this._secure, this.instances, this.selectedId, this._credentials, this._passwords);

  static const _listKey = 'instances.v1';
  static const _selectedKey = 'instances.selected';

  final SharedPreferences prefs;
  final FlutterSecureStorage _secure;
  List<Instance> instances;
  String? selectedId;
  final Map<String, String> _credentials;
  final Map<String, String> _passwords;

  static const secureStorage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    // The data protection keychain needs a signed app with a team; the
    // desktop builds are unsigned.
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  static Future<InstanceRepository> load({SharedPreferences? prefs}) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    var list = <Instance>[];
    final raw = p.getString(_listKey);
    if (raw != null) {
      try {
        list = (jsonDecode(raw) as List).map((e) => Instance.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) {}
    }
    final credentials = <String, String>{};
    final passwords = <String, String>{};
    // One read of the whole store: each keychain / keystore round trip costs
    // tens of milliseconds at start, two per panel before.
    var stored = const <String, String>{};
    try {
      stored = await secureStorage.readAll();
    } catch (_) {}
    for (final instance in list) {
      final c = stored['${instance.id}.credential'];
      if (c != null) credentials[instance.id] = c;
      final pw = stored['${instance.id}.password'];
      if (pw != null) passwords[instance.id] = pw;
    }
    var selected = p.getString(_selectedKey);
    if (!list.any((i) => i.id == selected)) selected = list.isEmpty ? null : list.first.id;
    return InstanceRepository._(p, secureStorage, list, selected, credentials, passwords);
  }

  String? credential(String id) => _credentials[id];
  String? password(String id) => _passwords[id];

  Future<void> saveList() async {
    await prefs.setString(_listKey, jsonEncode(instances.map((i) => i.toJson()).toList()));
    if (selectedId == null) {
      await prefs.remove(_selectedKey);
    } else {
      await prefs.setString(_selectedKey, selectedId!);
    }
  }

  Future<void> setCredential(String id, String? value) async {
    if (value == null || value.isEmpty) {
      _credentials.remove(id);
      await _secure.delete(key: '$id.credential');
    } else {
      _credentials[id] = value;
      await _secure.write(key: '$id.credential', value: value);
    }
  }

  Future<void> setPassword(String id, String? value) async {
    if (value == null || value.isEmpty) {
      _passwords.remove(id);
      await _secure.delete(key: '$id.password');
    } else {
      _passwords[id] = value;
      await _secure.write(key: '$id.password', value: value);
    }
  }

  Future<void> removeSecrets(String id) async {
    await setCredential(id, null);
    await setPassword(id, null);
  }
}

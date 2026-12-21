import 'dart:convert';
import 'dart:isolate';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pinenacl/digests.dart' show Hash;
import 'package:pinenacl/ed25519.dart' as ed25519;
import 'package:shared_preferences/shared_preferences.dart';

import '../../state/repository.dart';

/// OpenSSH 风格的指纹：SHA256:base64（去掉填充）
String sshFingerprint(Uint8List blob) => 'SHA256:${base64.encode(Hash.sha256(blob)).replaceAll('=', '')}';

/// ssh-ed25519 → ED25519，与 OpenSSH 提示里的写法一致
String sshKeyTypeLabel(String type) => switch (type) {
  'ssh-ed25519' => 'ED25519',
  'ssh-rsa' || 'rsa-sha2-256' || 'rsa-sha2-512' => 'RSA',
  final t when t.startsWith('ecdsa-') => 'ECDSA',
  final t => t.toUpperCase(),
};

/// 保存在 App 里的一把 SSH 私钥
@immutable
class SshKey {
  const SshKey({required this.name, required this.pem, required this.publicKey});

  final String name;

  /// 私钥原文（加密的私钥保持加密，口令不保存）
  final String pem;

  /// 公钥行：ssh-ed25519 AAAA… 名称，可直接写进 authorized_keys
  final String publicKey;

  bool get encrypted => SSHKeyPair.isEncryptedPem(pem);

  String get type => publicKey.split(' ').first;

  String get typeLabel => sshKeyTypeLabel(type);

  String get fingerprint {
    final parts = publicKey.split(' ');
    if (parts.length < 2) return '';
    try {
      return sshFingerprint(base64.decode(parts[1]));
    } catch (_) {
      return '';
    }
  }
}

/// 钥匙串读不出或写不进：读取成功前拒绝一切修改，以免用空列表覆盖已保存的私钥。
class SshKeyStoreException implements Exception {
  const SshKeyStoreException(this.cause);

  final Object cause;

  @override
  String toString() => 'SSH key storage unavailable: $cause';
}

/// SSH 私钥：整体存在系统钥匙串里（iOS Keychain、Android Keystore 加密），不进备份、不上传。
class SshKeyStore extends ChangeNotifier {
  SshKeyStore({FlutterSecureStorage? storage}) : _storage = storage ?? InstanceRepository.secureStorage;

  static final instance = SshKeyStore();

  static const _storageKey = 'ssh.keys';

  /// 密钥名用在 `ssh -i 名称` 里
  static final namePattern = RegExp(r'^[A-Za-z0-9._-]{1,40}$');

  final FlutterSecureStorage _storage;

  /// 成功读取后才有值；为 null 时不允许写入
  List<SshKey>? _keys;

  /// 读不懂的条目原样保留，保存时写回
  Map<String, dynamic> _unparsed = const {};
  Object? _loadError;

  List<SshKey> get keys => _keys ?? const [];

  /// 最近一次读取失败的原因（读取成功后清空）
  Object? get loadError => _loadError;

  /// 读取已保存的私钥。读取或解析失败时不缓存，抛出 [SshKeyStoreException]，下次调用会重新读取。
  Future<List<SshKey>> load() async {
    final cached = _keys;
    if (cached != null) return cached;
    final list = <SshKey>[];
    final unparsed = <String, dynamic>{};
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        for (final MapEntry(:key, :value) in map.entries) {
          final pem = value is Map ? value['pem'] : null;
          final pub = value is Map ? value['pub'] : null;
          if (pem is String && pub is String) {
            list.add(SshKey(name: key, pem: pem, publicKey: pub));
          } else {
            unparsed[key] = value;
          }
        }
      }
    } catch (e) {
      _loadError = e;
      notifyListeners();
      throw SshKeyStoreException(e);
    }
    // 并发的 load 可能已经先完成
    if (_keys case final done?) return done;
    _keys = list;
    _unparsed = unparsed;
    _loadError = null;
    notifyListeners();
    return list;
  }

  SshKey? byName(String name) {
    for (final key in keys) {
      if (key.name == name) return key;
    }
    return null;
  }

  /// 没被占用的默认名：id_ed25519、id_ed25519_2…
  String freeName([String base = 'id_ed25519']) {
    if (byName(base) == null) return base;
    for (var i = 2; ; i++) {
      if (byName('${base}_$i') == null) return '${base}_$i';
    }
  }

  /// 导入私钥。加密的私钥要给 [passphrase]，只用来校验和读出公钥。
  Future<SshKey> import(String name, String pem, {String? passphrase}) async {
    final text = '${pem.trim()}\n';
    final pairs = await decode(text, passphrase);
    if (pairs.isEmpty) throw const FormatException('no key found');
    return _add(SshKey(name: name, pem: text, publicKey: publicLine(pairs.first, name)));
  }

  /// 生成 Ed25519 密钥
  Future<SshKey> generate(String name) async {
    final signing = ed25519.SigningKey.generate();
    final pair = OpenSSHEd25519KeyPair(
      Uint8List.fromList(signing.verifyKey.asTypedList),
      Uint8List.fromList(signing.asTypedList),
      name,
    );
    return _add(SshKey(name: name, pem: pair.toPem(), publicKey: publicLine(pair, name)));
  }

  Future<void> delete(String name) async {
    final current = await load();
    await _save([...current.where((k) => k.name != name)]);
  }

  Future<SshKey> _add(SshKey key) async {
    final current = await load();
    await _save([...current.where((k) => k.name != key.name), key]);
    return key;
  }

  /// 只在读取成功后写入；写入成功才更新内存里的列表
  Future<void> _save(List<SshKey> next) async {
    if (_keys == null) throw SshKeyStoreException(_loadError ?? StateError('keys not loaded'));
    final map = <String, dynamic>{
      ..._unparsed,
      for (final key in next) key.name: {'pem': key.pem, 'pub': key.publicKey},
    };
    try {
      await _storage.write(key: _storageKey, value: jsonEncode(map));
    } catch (e) {
      throw SshKeyStoreException(e);
    }
    _keys = next;
    notifyListeners();
  }

  /// 解析私钥；加密私钥的 bcrypt 很慢，放到后台 isolate
  static Future<List<SSHKeyPair>> decode(String pem, String? passphrase) {
    if (!SSHKeyPair.isEncryptedPem(pem)) return Future.value(SSHKeyPair.fromPem(pem));
    return Isolate.run(() => SSHKeyPair.fromPem(pem, passphrase));
  }

  static String publicLine(SSHKeyPair pair, String comment) {
    final blob = pair.toPublicKey().encode();
    return '${SSHHostKey.getType(blob)} ${base64.encode(blob)} $comment';
  }
}

/// known_hosts 里的一行，用于显示
@immutable
class SshKnownHost {
  const SshKnownHost({required this.index, required this.hosts, required this.type, required this.fingerprint});

  /// 在文件里的行号（从 0 开始）
  final int index;
  final String hosts;
  final String type;
  final String fingerprint;

  bool get hashed => hosts.startsWith('|');
}

/// 已知主机（known_hosts 格式），存在本地设置里。主机公钥本身是公开信息。
class SshKnownHostsStore extends ChangeNotifier {
  SshKnownHostsStore(this._prefs);

  static const _prefsKey = 'ssh.knownHosts';

  final SharedPreferences _prefs;

  String get text => _prefs.getString(_prefsKey) ?? '';

  SSHKnownHostStatus verify(String host, Uint8List hostKey, int port) {
    try {
      return SSHKnownHosts.parse(text).verify(host, hostKey, port: port);
    } catch (_) {
      return SSHKnownHostStatus.unknown;
    }
  }

  Future<void> add(String host, int port, Uint8List hostKey) async {
    final line = SSHKnownHosts.line(host, hostKey, port: port);
    final current = text;
    await _write(current.isEmpty || current.endsWith('\n') ? '$current$line\n' : '$current\n$line\n');
  }

  /// 删掉主机的全部记录，返回删掉的行数（ssh-keygen -R）
  Future<int> remove(String host, int port) async {
    final current = text;
    final next = SSHKnownHosts.removeHost(current, host, port: port);
    final removed = _lines(current).length - _lines(next).length;
    if (removed > 0) await _write(next);
    return removed;
  }

  Future<void> removeAt(int index) async {
    final lines = text.split('\n');
    if (index < 0 || index >= lines.length) return;
    lines.removeAt(index);
    await _write(lines.join('\n'));
  }

  List<SshKnownHost> get entries {
    final result = <SshKnownHost>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      var fields = line.split(RegExp(r'\s+'));
      if (fields.first.startsWith('@')) fields = fields.sublist(1);
      if (fields.length < 3) continue;
      var fingerprint = '';
      try {
        fingerprint = sshFingerprint(base64.decode(fields[2]));
      } catch (_) {}
      result.add(SshKnownHost(index: i, hosts: fields[0], type: sshKeyTypeLabel(fields[1]), fingerprint: fingerprint));
    }
    return result;
  }

  static List<String> _lines(String text) => text.split('\n').where((l) => l.trim().isNotEmpty).toList();

  Future<void> _write(String value) async {
    await _prefs.setString(_prefsKey, value);
    notifyListeners();
  }
}

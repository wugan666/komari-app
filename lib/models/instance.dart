import 'dart:math';

enum AuthMode {
  password,
  apiKey,
  guest;

  static AuthMode parse(Object? value) =>
      AuthMode.values.firstWhere((m) => m.name == value, orElse: () => AuthMode.guest);
}

/// 一个 Komari 面板实例。凭据不在这里，存在安全存储里（见 InstanceRepository）。
class Instance {
  const Instance({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.authMode,
    this.username = '',
    this.notify = true,
  });

  final String id;
  final String name;
  final String baseUrl;
  final AuthMode authMode;
  final String username;

  /// 安卓后台轮询是否为这个面板发通知
  final bool notify;

  bool get isAdmin => authMode != AuthMode.guest;
  String get displayHost {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || uri.host.isEmpty) return baseUrl;
    return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  }
  String get displayName => name.isEmpty ? displayHost : name;

  static String newId() {
    final r = Random.secure();
    String hex(int n) => List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-${(8 + r.nextInt(4)).toRadixString(16)}${hex(3)}-${hex(12)}'.toUpperCase();
  }

  Instance copyWith({String? name, String? baseUrl, AuthMode? authMode, String? username, bool? notify}) => Instance(
    id: id,
    name: name ?? this.name,
    baseUrl: baseUrl ?? this.baseUrl,
    authMode: authMode ?? this.authMode,
    username: username ?? this.username,
    notify: notify ?? this.notify,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'baseURL': baseUrl,
    'authMode': authMode.name,
    'username': username,
    'notify': notify,
  };

  factory Instance.fromJson(Map<String, dynamic> json) => Instance(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    baseUrl: json['baseURL'] as String? ?? '',
    authMode: AuthMode.parse(json['authMode']),
    username: json['username'] as String? ?? '',
    notify: json['notify'] as bool? ?? true,
  );
}

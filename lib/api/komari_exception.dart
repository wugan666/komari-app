enum KomariErrorKind { invalidUrl, unauthorized, twoFactorRequired, http, rpc, decoding, network }

class KomariException implements Exception {
  const KomariException(this.kind, this.message, {this.code});

  const KomariException.unauthorized([String message = '']) : this(KomariErrorKind.unauthorized, message, code: 401);
  const KomariException.twoFactor([String message = '2FA code is required'])
    : this(KomariErrorKind.twoFactorRequired, message);

  final KomariErrorKind kind;
  final String message;

  /// HTTP 状态码或 JSON-RPC 错误码
  final int? code;

  bool get isUnauthorized => kind == KomariErrorKind.unauthorized;
  bool get isTwoFactorRequired => kind == KomariErrorKind.twoFactorRequired;

  /// 权限不足（游客或 API Key 缺少 scope）
  bool get isPermissionDenied =>
      (kind == KomariErrorKind.rpc && code == -32041) || (kind == KomariErrorKind.http && code == 403);

  @override
  String toString() => message.isNotEmpty ? message : '${kind.name}${code == null ? '' : ' $code'}';
}

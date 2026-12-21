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

  /// 主控要求为这次敏感操作做 2FA 二次验证（JSON-RPC 错误或 HTTP 401 都带这句）
  bool get isStepUpRequired => isTwoFactorRequired || isStepUpMessage(message);

  static bool isStepUpMessage(String message) => message.toLowerCase().contains('2fa code is required');

  /// 权限不足（游客或 API Key 缺少 scope）
  /// The panel has no such method (JSON-RPC -32601): a feature of a newer
  /// or another build of Komari.
  bool get isUnsupported => kind == KomariErrorKind.rpc && code == -32601;

  /// The text for [isUnsupported], set from the app's localizations.
  static String unsupportedText = 'This panel does not support this feature';

  bool get isPermissionDenied =>
      (kind == KomariErrorKind.rpc && code == -32041) || (kind == KomariErrorKind.http && code == 403);

  @override
  String toString() {
    if (isUnsupported) return unsupportedText;
    return message.isNotEmpty ? message : '${kind.name}${code == null ? '' : ' $code'}';
  }
}

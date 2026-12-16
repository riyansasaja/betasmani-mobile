class AuthUser {
  final int id;
  final String nip;
  final String name;

  const AuthUser({required this.id, required this.nip, required this.name});

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: (json['id'] as num?)?.toInt() ?? 0,
        nip: json['nip'] as String? ?? '',
        name: json['name'] as String? ?? '',
      );
}

class DeviceInfo {
  final String status;
  final String? code;
  final bool mobileAccessGranted;

  const DeviceInfo({required this.status, this.code, this.mobileAccessGranted = false});

  factory DeviceInfo.fromJson(Map<String, dynamic> json) => DeviceInfo(
        status: json['status'] as String? ?? 'pending',
        code: (json['code'] ?? json['device_code']) as String?,
        mobileAccessGranted: json['mobile_access_granted'] as bool? ?? false,
      );
}

class AuthSession {
  final String accessToken;
  final bool requiresPasswordChange;
  final AuthUser user;
  final DeviceInfo? device;

  const AuthSession({required this.accessToken, required this.requiresPasswordChange, required this.user, this.device});

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        accessToken: json['access_token'] as String? ?? '',
        requiresPasswordChange: json['requires_password_change'] as bool? ?? false,
        user: AuthUser.fromJson((json['user'] as Map?)?.cast<String, dynamic>() ?? const {}),
        device: (json['device'] as Map?) == null
            ? null
            : DeviceInfo.fromJson((json['device'] as Map).cast<String, dynamic>()),
      );
}

class AuthException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  final Duration? retryAfter;
  const AuthException(this.message, {this.statusCode, this.code, this.retryAfter});
  @override
  String toString() => message;
}

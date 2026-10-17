class AuthResponse {
  final String token;
  final String name;
  final String email;
  final String role;
  /// ISO time the session ends unless refreshed (null on older servers).
  final String? expiresAt;

  const AuthResponse({
    required this.token,
    required this.name,
    required this.email,
    required this.role,
    this.expiresAt,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
        token: json['token'] as String,
        name:  (json['name'] ?? '') as String,
        email: (json['email'] ?? '') as String,
        role:  (json['role'] ?? 'CUSTOMER') as String,
        expiresAt: json['expiresAt'] as String?,
      );
}

class AuthUser {
  final String name;
  final String email;
  final String role;

  const AuthUser({
    required this.name,
    required this.email,
    required this.role,
  });
}

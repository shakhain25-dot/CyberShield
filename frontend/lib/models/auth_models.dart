class AuthUser {
  final String id;
  final String fullName;
  final String email;

  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final email = json['email'];
    final fullName = json['full_name'] ?? json['fullName'] ?? json['name'];

    if (id == null || email is! String || email.isEmpty) {
      throw const FormatException('Invalid user payload received from server.');
    }

    return AuthUser(
      id: id.toString(),
      fullName: (fullName is String && fullName.trim().isNotEmpty)
          ? fullName.trim()
          : email,
      email: email.trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
    };
  }
}

class AuthSession {
  final String accessToken;
  final String tokenType;
  final AuthUser user;
  final DateTime? expiresAt;

  const AuthSession({
    required this.accessToken,
    this.tokenType = 'bearer',
    required this.user,
    this.expiresAt,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final token = json['access_token'] ?? json['token'];
    final tokenType = json['token_type'];
    final rawUser = json['user'];
    final rawExpiresAt = json['expires_at'];

    if (token is! String || token.isEmpty) {
      throw const FormatException('Missing access token in auth response.');
    }
    if (rawUser is! Map<String, dynamic>) {
      throw const FormatException('Missing user object in auth response.');
    }

    return AuthSession(
      accessToken: token,
      tokenType: (tokenType is String && tokenType.isNotEmpty)
          ? tokenType
          : 'bearer',
      user: AuthUser.fromJson(rawUser),
      expiresAt:
          rawExpiresAt is String ? DateTime.tryParse(rawExpiresAt) : null,
    );
  }
}

class LoginRequest {
  final String email;
  final String password;
  final bool rememberMe;

  const LoginRequest({
    required this.email,
    required this.password,
    required this.rememberMe,
  });

  Map<String, dynamic> toJson() {
    return {
      'email': email.trim().toLowerCase(),
      'password': password,
      'remember_me': rememberMe,
    };
  }
}

class RegisterRequest {
  final String fullName;
  final String email;
  final String password;
  final bool acceptedTerms;

  const RegisterRequest({
    required this.fullName,
    required this.email,
    required this.password,
    required this.acceptedTerms,
  });

  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'accepted_terms': acceptedTerms,
    };
  }
}

class ForgotPasswordRequest {
  final String email;

  const ForgotPasswordRequest({required this.email});

  Map<String, dynamic> toJson() {
    return {
      'email': email.trim().toLowerCase(),
    };
  }
}

class ResetPasswordRequest {
  final String token;
  final String newPassword;

  const ResetPasswordRequest({
    required this.token,
    required this.newPassword,
  });

  Map<String, dynamic> toJson() {
    return {
      'token': token.trim(),
      'new_password': newPassword,
    };
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/auth_models.dart';
import 'token_storage.dart';

export 'token_storage.dart';

class AuthException implements Exception {
  final String message;
  final int? statusCode;
  final bool endpointUnavailable;

  const AuthException(
    this.message, {
    this.statusCode,
    this.endpointUnavailable = false,
  });

  @override
  String toString() => statusCode != null
      ? 'AuthException($statusCode): $message'
      : 'AuthException: $message';
}

class AuthService extends ChangeNotifier {
  static const Duration requestTimeout = Duration(seconds: 15);
  static const Map<String, String> _baseHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  final http.Client? client;
  final TokenStorage tokenStorage;

  AuthSession? _session;
  bool _isBusy = false;
  bool _isRestoring = false;

  AuthService({
    this.client,
    TokenStorage? tokenStorage,
  }) : tokenStorage = tokenStorage ?? SecureTokenStorage();

  AuthSession? get session => _session;
  AuthUser? get currentUser => _session?.user;
  bool get isAuthenticated => _session != null;
  bool get isBusy => _isBusy;
  bool get isRestoring => _isRestoring;

  Uri _buildUri(String path) {
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    return Uri.parse('$base$path');
  }

  Map<String, String> _authHeaders(String? token) {
    if (token == null || token.isEmpty) {
      return _baseHeaders;
    }
    return {
      ..._baseHeaders,
      'Authorization': 'Bearer $token',
    };
  }

  Future<AuthSession> login(LoginRequest request) async {
    _setBusy(true);
    try {
      final json = await _postJson('/auth/login', request.toJson());
      final parsed = _parse(() => AuthSession.fromJson(json));

      // Validate the freshly issued token and retrieve the authenticated user.
      final AuthUser verifiedUser;
      try {
        verifiedUser = await _fetchCurrentUser(parsed.accessToken);
      } on AuthException {
        await tokenStorage.deleteToken();
        _session = null;
        throw const AuthException(
          'Your session could not be verified. Please sign in again.',
        );
      }

      final session = AuthSession(
        accessToken: parsed.accessToken,
        tokenType: parsed.tokenType,
        user: verifiedUser,
        expiresAt: parsed.expiresAt,
      );

      _session = session;
      if (request.rememberMe) {
        await tokenStorage.writeToken(session.accessToken);
      } else {
        await tokenStorage.deleteToken();
      }
      notifyListeners();
      return session;
    } finally {
      _setBusy(false);
    }
  }

  Future<String> register(RegisterRequest request) async {
    _setBusy(true);
    try {
      final json = await _postJson('/auth/register', request.toJson());
      final message = json['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
      return 'Account created successfully. Please sign in.';
    } finally {
      _setBusy(false);
    }
  }

  Future<String> sendPasswordReset(ForgotPasswordRequest request) async {
    _setBusy(true);
    try {
      final json = await _postJson('/auth/forgot-password', request.toJson());
      final message = json['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
      return 'If an account exists for that email address, '
          'a password reset request has been recorded.';
    } finally {
      _setBusy(false);
    }
  }

  Future<String> resetPassword(ResetPasswordRequest request) async {
    _setBusy(true);
    try {
      final json = await _postJson('/auth/reset-password', request.toJson());
      final message = json['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
      return 'Password reset successfully. Please sign in with your new password.';
    } finally {
      _setBusy(false);
    }
  }

  Future<AuthUser> _fetchCurrentUser(String token) async {
    late final http.Response response;
    final uri = _buildUri('/auth/me');

    try {
      final httpClient = client;
      response = await (httpClient != null
              ? httpClient.get(uri, headers: _authHeaders(token))
              : http.get(uri, headers: _authHeaders(token)))
          .timeout(requestTimeout);
    } on TimeoutException {
      throw const AuthException(
        'Request timed out after 15 seconds. Check that the CyberShield AI backend is running.',
      );
    } on http.ClientException catch (error) {
      throw AuthException(
        'Unable to reach the authentication server: ${error.message}',
      );
    } catch (error) {
      throw AuthException('Network error: $error');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException(
        _extractErrorMessage(response),
        statusCode: response.statusCode,
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object response.');
      }
      return AuthUser.fromJson(decoded);
    } catch (error) {
      throw AuthException('Unexpected server response format: $error');
    }
  }

  Future<void> restoreSession() async {
    _isRestoring = true;
    notifyListeners();
    try {
      String? token;
      try {
        token = await tokenStorage.readToken();
      } catch (_) {
        token = null;
      }
      if (token == null || token.isEmpty) {
        _session = null;
        return;
      }

      try {
        final user = await _fetchCurrentUser(token);
        _session = AuthSession(accessToken: token, user: user);
      } on AuthException catch (error) {
        _session = null;
        // Expired, revoked, or otherwise rejected tokens are removed locally.
        // On a network failure the token is kept so a later launch can retry.
        if (error.statusCode == 401 || error.statusCode == 403) {
          await tokenStorage.deleteToken();
        }
      } catch (_) {
        _session = null;
      }
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final token = _session?.accessToken ?? await tokenStorage.readToken();
    _setBusy(true);
    try {
      if (token != null && token.isNotEmpty) {
        final uri = _buildUri('/auth/logout');
        final httpClient = client;
        await (httpClient != null
                ? httpClient.post(uri, headers: _authHeaders(token))
                : http.post(uri, headers: _authHeaders(token)))
            .timeout(requestTimeout);
      }
    } catch (_) {
      // Always clear the local session even if the logout endpoint is unreachable.
    } finally {
      try {
        await tokenStorage.deleteToken();
      } catch (_) {
        // Ignore storage errors while logging out; in-memory session is cleared.
      }
      _session = null;
      _setBusy(false);
    }
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    late final http.Response response;
    final uri = _buildUri(path);
    final body = jsonEncode(payload);

    try {
      final httpClient = client;
      response = await (httpClient != null
              ? httpClient.post(uri, headers: _baseHeaders, body: body)
              : http.post(uri, headers: _baseHeaders, body: body))
          .timeout(requestTimeout);
    } on TimeoutException {
      throw const AuthException(
        'Request timed out after 15 seconds. Check that the CyberShield AI backend is running.',
      );
    } on http.ClientException catch (error) {
      throw AuthException(
        'Unable to reach the authentication server: ${error.message}',
      );
    } catch (error) {
      throw AuthException('Network error: $error');
    }

    if (response.statusCode == 404 || response.statusCode == 405) {
      throw AuthException(
        'Backend endpoint "$path" is not available. Check that the CyberShield AI authentication service is running.',
        statusCode: response.statusCode,
        endpointUnavailable: true,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException(
        _extractErrorMessage(response),
        statusCode: response.statusCode,
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object response.');
      }
      return decoded;
    } on FormatException catch (error) {
      throw AuthException(
        'Invalid JSON received from server: ${error.message}',
        statusCode: response.statusCode,
      );
    }
  }

  T _parse<T>(T Function() parser) {
    try {
      return parser();
    } catch (error) {
      throw AuthException('Unexpected server response format: $error');
    }
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['detail'] != null) {
        final detail = decoded['detail'];
        if (detail is String && detail.trim().isNotEmpty) {
          return detail.trim();
        }
        if (detail is List) {
          final messages = detail
              .map((item) {
                if (item is Map && item['msg'] is String) {
                  return (item['msg'] as String)
                      .replaceFirst(RegExp(r'^Value error,\s*'), '')
                      .trim();
                }
                return null;
              })
              .whereType<String>()
              .where((message) => message.isNotEmpty)
              .toList();
          if (messages.isNotEmpty) {
            return messages.join('\n');
          }
        }
      }
    } on FormatException {
      // Fall back to status code message below.
    }

    final trimmed = response.body.trim();
    if (trimmed.isNotEmpty) {
      return 'Server error (${response.statusCode}): $trimmed';
    }
    return 'Authentication failed (${response.statusCode}).';
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }
}

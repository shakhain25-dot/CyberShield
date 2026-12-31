import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String validToken = 'valid-token';
const String validResetToken = 'valid-reset-token-123456';
const String testUserFullName = 'Test User';
const String testUserEmail = 'user@example.com';
const String testUserPassword = 'StrongPass1';

const Map<String, dynamic> testUserJson = {
  'id': 'user-1',
  'full_name': testUserFullName,
  'email': testUserEmail,
  'accepted_terms': true,
  'created_at': '2026-01-01T00:00:00Z',
};

const Map<String, String> jsonHeaders = {
  'content-type': 'application/json; charset=utf-8',
};

const String genericForgotPasswordMessage =
    'If an account exists for that email address, a password reset request has been '
    'recorded. Email delivery is not configured on this server, so no email was sent; '
    'ask the administrator to check the server log for the reset link.';

http.Response jsonResponse(Object body, int statusCode) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: jsonHeaders,
  );
}

String? _authorization(http.BaseRequest request) {
  return request.headers['Authorization'] ?? request.headers['authorization'];
}

/// Mocked CyberShield AI backend used by Dart and widget tests.
///
/// Login succeeds only for [testUserEmail] / [testUserPassword].
/// `/auth/me` and `/auth/logout` accept only [validToken].
MockClient buildMockBackend({
  List<http.Request>? recorded,
  bool registrationConflict = false,
}) {
  return MockClient((request) async {
    recorded?.add(request);
    final path = request.url.path;

    if (request.method == 'POST' && path == '/auth/login') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['email'] == testUserEmail &&
          body['password'] == testUserPassword) {
        return jsonResponse({
          'access_token': validToken,
          'token_type': 'bearer',
          'expires_at': '2030-01-01T00:00:00Z',
          'remember_me': body['remember_me'] ?? false,
          'user': testUserJson,
        }, 200);
      }
      return jsonResponse({'detail': 'Invalid email or password.'}, 401);
    }

    if (request.method == 'GET' && path == '/auth/me') {
      if (_authorization(request) == 'Bearer $validToken') {
        return jsonResponse(testUserJson, 200);
      }
      return jsonResponse({'detail': 'Access token has expired.'}, 401);
    }

    if (request.method == 'POST' && path == '/auth/logout') {
      if (_authorization(request) == 'Bearer $validToken') {
        return jsonResponse({'message': 'You have been signed out.'}, 200);
      }
      return jsonResponse({'detail': 'Access token has been revoked.'}, 401);
    }

    if (request.method == 'POST' && path == '/auth/register') {
      if (registrationConflict) {
        return jsonResponse(
          {'detail': 'An account with this email already exists.'},
          409,
        );
      }
      return jsonResponse({
        'message': 'Account created successfully. Please sign in.',
        'user': {
          ...testUserJson,
          'email': (jsonDecode(request.body) as Map)['email'],
        },
      }, 201);
    }

    if (request.method == 'POST' && path == '/auth/forgot-password') {
      return jsonResponse({'message': genericForgotPasswordMessage}, 200);
    }

    if (request.method == 'POST' && path == '/auth/reset-password') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['token'] == validResetToken) {
        return jsonResponse({
          'message':
              'Password has been reset successfully. Please sign in with your new password.',
        }, 200);
      }
      return jsonResponse(
        {'detail': 'Invalid or expired password reset token.'},
        400,
      );
    }

    if (request.method == 'GET' && path == '/health') {
      return jsonResponse({
        'status': 'running',
        'transaction_models_loaded': 3,
        'phishing_model_loaded': true,
      }, 200);
    }

    return jsonResponse({'detail': 'Not Found'}, 404);
  });
}

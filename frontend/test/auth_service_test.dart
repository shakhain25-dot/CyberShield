import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:frontend/models/auth_models.dart';
import 'package:frontend/services/auth_service.dart';

import 'test_helpers.dart';

void main() {
  group('AuthService API integration', () {
    test('login validates token via /auth/me and stores token when Remember Me is set', () async {
      final recorded = <http.Request>[];
      final storage = InMemoryTokenStorage();
      final service = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: storage,
      );

      final session = await service.login(
        const LoginRequest(
          email: 'User@Example.com',
          password: testUserPassword,
          rememberMe: true,
        ),
      );

      expect(session.accessToken, validToken);
      expect(session.user.fullName, testUserFullName);
      expect(service.isAuthenticated, isTrue);
      expect(await storage.readToken(), validToken);

      final loginRequest = recorded.firstWhere((r) => r.url.path == '/auth/login');
      final body = jsonDecode(loginRequest.body) as Map<String, dynamic>;
      expect(body['email'], testUserEmail);
      expect(body['password'], testUserPassword);
      expect(body['remember_me'], isTrue);

      final meRequest = recorded.firstWhere((r) => r.url.path == '/auth/me');
      expect(meRequest.headers['Authorization'], 'Bearer $validToken');
    });

    test('login without Remember Me keeps session in memory only', () async {
      final storage = InMemoryTokenStorage();
      await storage.writeToken('old-token');
      final service = AuthService(
        client: buildMockBackend(),
        tokenStorage: storage,
      );

      await service.login(
        const LoginRequest(
          email: testUserEmail,
          password: testUserPassword,
          rememberMe: false,
        ),
      );

      expect(service.isAuthenticated, isTrue);
      expect(await storage.readToken(), isNull);
    });

    test('login surfaces generic API error for invalid credentials', () async {
      final storage = InMemoryTokenStorage();
      final service = AuthService(
        client: buildMockBackend(),
        tokenStorage: storage,
      );

      await expectLater(
        service.login(
          const LoginRequest(
            email: testUserEmail,
            password: 'WrongPass9',
            rememberMe: true,
          ),
        ),
        throwsA(
          isA<AuthException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.message, 'message', 'Invalid email or password.'),
        ),
      );
      expect(service.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
    });

    test('login surfaces network failures', () async {
      final client = MockClient((_) async {
        throw http.ClientException('Connection refused');
      });
      final service = AuthService(
        client: client,
        tokenStorage: InMemoryTokenStorage(),
      );

      await expectLater(
        service.login(
          const LoginRequest(
            email: testUserEmail,
            password: testUserPassword,
            rememberMe: false,
          ),
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Unable to reach the authentication server'),
          ),
        ),
      );
    });

    test('login fails if issued token cannot be validated by /auth/me', () async {
      final storage = InMemoryTokenStorage();
      final client = MockClient((request) async {
        if (request.url.path == '/auth/login') {
          return jsonResponse({
            'access_token': 'not-yet-valid',
            'token_type': 'bearer',
            'user': testUserJson,
          }, 200);
        }
        return jsonResponse({'detail': 'Invalid access token.'}, 401);
      });
      final service = AuthService(client: client, tokenStorage: storage);

      await expectLater(
        service.login(
          const LoginRequest(
            email: testUserEmail,
            password: testUserPassword,
            rememberMe: true,
          ),
        ),
        throwsA(isA<AuthException>()),
      );
      expect(service.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
    });

    test('registration sends terms acceptance and returns server message', () async {
      final recorded = <http.Request>[];
      final service = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: InMemoryTokenStorage(),
      );

      final message = await service.register(
        const RegisterRequest(
          fullName: '  New User  ',
          email: 'New.User@Example.com',
          password: testUserPassword,
          acceptedTerms: true,
        ),
      );

      expect(message, 'Account created successfully. Please sign in.');
      final request = recorded.single;
      expect(request.url.path, '/auth/register');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['full_name'], 'New User');
      expect(body['email'], 'new.user@example.com');
      expect(body['password'], testUserPassword);
      expect(body['accepted_terms'], isTrue);
    });

    test('duplicate registration error is surfaced', () async {
      final service = AuthService(
        client: buildMockBackend(registrationConflict: true),
        tokenStorage: InMemoryTokenStorage(),
      );

      await expectLater(
        service.register(
          const RegisterRequest(
            fullName: 'Test User',
            email: testUserEmail,
            password: testUserPassword,
            acceptedTerms: true,
          ),
        ),
        throwsA(
          isA<AuthException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having(
                (e) => e.message,
                'message',
                'An account with this email already exists.',
              ),
        ),
      );
    });

    test('FastAPI validation error lists are formatted readably', () async {
      final client = MockClient((_) async {
        return jsonResponse({
          'detail': [
            {
              'type': 'value_error',
              'loc': ['body', 'password'],
              'msg': 'Value error, Password must include at least one uppercase letter.',
            },
            {
              'type': 'value_error',
              'loc': ['body', 'accepted_terms'],
              'msg': 'Value error, You must accept the Terms and Conditions to register.',
            },
          ],
        }, 422);
      });
      final service = AuthService(client: client, tokenStorage: InMemoryTokenStorage());

      await expectLater(
        service.register(
          const RegisterRequest(
            fullName: 'Test User',
            email: testUserEmail,
            password: 'weakpass',
            acceptedTerms: false,
          ),
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'Password must include at least one uppercase letter.\n'
                'You must accept the Terms and Conditions to register.',
          ),
        ),
      );
    });

    test('forgot password returns backend generic message', () async {
      final recorded = <http.Request>[];
      final service = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: InMemoryTokenStorage(),
      );

      final message = await service.sendPasswordReset(
        const ForgotPasswordRequest(email: 'User@Example.com'),
      );

      expect(message, genericForgotPasswordMessage);
      expect(message, isNot(contains('has been sent')));
      final body = jsonDecode(recorded.single.body) as Map<String, dynamic>;
      expect(body['email'], testUserEmail);
    });

    test('reset password sends token and new password', () async {
      final recorded = <http.Request>[];
      final service = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: InMemoryTokenStorage(),
      );

      final message = await service.resetPassword(
        const ResetPasswordRequest(
          token: validResetToken,
          newPassword: 'NewerPass2',
        ),
      );

      expect(message, contains('reset successfully'));
      final body = jsonDecode(recorded.single.body) as Map<String, dynamic>;
      expect(body['token'], validResetToken);
      expect(body['new_password'], 'NewerPass2');

      await expectLater(
        service.resetPassword(
          const ResetPasswordRequest(token: 'bogus-token-1234567890', newPassword: 'NewerPass2'),
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'Invalid or expired password reset token.',
          ),
        ),
      );
    });

    test('restoreSession validates stored token with /auth/me', () async {
      final recorded = <http.Request>[];
      final storage = InMemoryTokenStorage();
      await storage.writeToken(validToken);
      final service = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: storage,
      );

      await service.restoreSession();

      expect(service.isAuthenticated, isTrue);
      expect(service.currentUser?.email, testUserEmail);
      expect(recorded.single.url.path, '/auth/me');
      expect(service.isRestoring, isFalse);
    });

    test('restoreSession clears expired or revoked token', () async {
      final storage = InMemoryTokenStorage();
      await storage.writeToken('expired-token');
      final service = AuthService(
        client: buildMockBackend(),
        tokenStorage: storage,
      );

      await service.restoreSession();

      expect(service.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
    });

    test('restoreSession keeps token on transient network failure', () async {
      final storage = InMemoryTokenStorage();
      await storage.writeToken(validToken);
      final client = MockClient((_) async {
        throw http.ClientException('Backend offline');
      });
      final service = AuthService(client: client, tokenStorage: storage);

      await service.restoreSession();

      expect(service.isAuthenticated, isFalse);
      expect(await storage.readToken(), validToken);
    });

    test('logout calls /auth/logout and clears local credentials', () async {
      final recorded = <http.Request>[];
      final storage = InMemoryTokenStorage();
      final service = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: storage,
      );

      await service.login(
        const LoginRequest(
          email: testUserEmail,
          password: testUserPassword,
          rememberMe: true,
        ),
      );
      await service.logout();

      expect(service.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
      final logoutRequest = recorded.firstWhere((r) => r.url.path == '/auth/logout');
      expect(logoutRequest.headers['Authorization'], 'Bearer $validToken');
    });

    test('logout clears local credentials even if backend logout fails', () async {
      final storage = InMemoryTokenStorage();
      await storage.writeToken(validToken);
      final client = MockClient((request) async {
        if (request.url.path == '/auth/me') {
          return jsonResponse(testUserJson, 200);
        }
        return jsonResponse({'detail': 'server error'}, 500);
      });
      final service = AuthService(client: client, tokenStorage: storage);
      await service.restoreSession();
      expect(service.isAuthenticated, isTrue);

      await service.logout();

      expect(service.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
    });
  });
}

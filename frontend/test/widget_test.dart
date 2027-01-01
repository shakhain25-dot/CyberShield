import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:frontend/main.dart';
import 'package:frontend/services/api_service.dart';
import 'package:frontend/services/auth_service.dart';

import 'test_helpers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    required AuthService authService,
    http.Client? backendClient,
    Size size = const Size(1280, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MyApp(
        authService: authService,
        apiService: ApiService(client: backendClient ?? buildMockBackend()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
  }

  Future<void> fillLogin(
    WidgetTester tester, {
    String email = testUserEmail,
    String password = testUserPassword,
  }) async {
    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(find.byType(TextFormField).at(1), password);
  }

  Future<void> fillRegistration(
    WidgetTester tester, {
    String fullName = 'Ada Lovelace',
    String email = 'ada@example.com',
    String password = 'StrongPass1',
    String confirmPassword = 'StrongPass1',
  }) async {
    await tester.enterText(find.byType(TextFormField).at(0), fullName);
    await tester.enterText(find.byType(TextFormField).at(1), email);
    await tester.enterText(find.byType(TextFormField).at(2), password);
    await tester.enterText(find.byType(TextFormField).at(3), confirmPassword);
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    final finder = find.widgetWithText(ElevatedButton, label);
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
  }

  group('Login validation and password visibility', () {
    testWidgets('validates required fields and email/password formats', (
      tester,
    ) async {
      final recorded = <http.Request>[];
      final authService = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService);

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Secure Your Digital World'), findsOneWidget);

      await tapButton(tester, 'Login');
      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);

      await fillLogin(tester, email: 'not-an-email', password: 'abc');
      await tapButton(tester, 'Login');
      expect(find.text('Please enter a valid email address.'), findsOneWidget);
      expect(find.text('Password must be at least 6 characters.'), findsOneWidget);

      // No authentication request should be sent for client-side invalid input.
      expect(recorded.where((r) => r.url.path == '/auth/login'), isEmpty);
    });

    testWidgets('toggles password visibility on login and registration', (
      tester,
    ) async {
      final authService = AuthService(
        client: buildMockBackend(),
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService);

      bool passwordObscured() {
        final editable = tester.widget<EditableText>(
          find.byType(EditableText).at(1),
        );
        return editable.obscureText;
      }

      expect(passwordObscured(), isTrue);
      expect(find.byTooltip('Show password'), findsOneWidget);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();
      expect(passwordObscured(), isFalse);
      expect(find.byTooltip('Hide password'), findsOneWidget);

      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Show password'), findsNWidgets(2));
      await tester.tap(find.byTooltip('Show password').first);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hide password'), findsOneWidget);

      final passwordField = tester.widget<EditableText>(
        find.byType(EditableText).at(2),
      );
      expect(passwordField.obscureText, isFalse);
    });
  });

  group('Registration validation', () {
    testWidgets('validates fields, password strength, confirmation, and terms', (
      tester,
    ) async {
      final recorded = <http.Request>[];
      final authService = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService);
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      expect(find.text('Create Account'), findsWidgets);
      expect(find.text('Password strength'), findsOneWidget);

      await tapButton(tester, 'Create Account');
      expect(find.text('Please enter your full name.'), findsOneWidget);
      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.text('Please create a password.'), findsOneWidget);
      expect(find.text('Please confirm your password.'), findsOneWidget);
      expect(
        find.text('You must accept the Terms and Conditions to continue.'),
        findsOneWidget,
      );

      await fillRegistration(
        tester,
        password: 'weakpw',
        confirmPassword: 'weakpw',
      );
      await tapButton(tester, 'Create Account');
      expect(find.text('Password must be at least 8 characters.'), findsOneWidget);

      await fillRegistration(
        tester,
        password: 'alllowercase1',
        confirmPassword: 'alllowercase1',
      );
      await tapButton(tester, 'Create Account');
      expect(
        find.text('Include at least one uppercase letter.'),
        findsOneWidget,
      );

      await fillRegistration(tester, confirmPassword: 'Different1');
      await tapButton(tester, 'Create Account');
      expect(find.text('Passwords do not match.'), findsOneWidget);

      // Everything valid except the terms checkbox: still blocked client-side.
      await fillRegistration(tester);
      await tapButton(tester, 'Create Account');
      expect(
        find.text('You must accept the Terms and Conditions to continue.'),
        findsOneWidget,
      );
      expect(recorded.where((r) => r.url.path == '/auth/register'), isEmpty);
    });
  });

  group('Authentication API integration', () {
    testWidgets('login succeeds, stores token securely when remembered, and opens dashboard', (
      tester,
    ) async {
      final recorded = <http.Request>[];
      final storage = InMemoryTokenStorage();
      final client = buildMockBackend(recorded: recorded);
      final authService = AuthService(client: client, tokenStorage: storage);
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService, backendClient: client);

      await fillLogin(tester, email: 'User@Example.com');
      await tester.tap(find.text('Remember Me'));
      await tester.pumpAndSettle();
      await tapButton(tester, 'Login');

      // Existing protected application shell + dashboard is shown.
      expect(find.text('Banking Security Intelligence'), findsOneWidget);
      expect(find.text('Phishing Detection'), findsWidgets);
      expect(find.text('Transaction Fraud'), findsOneWidget);
      expect(find.text('Welcome Back'), findsNothing);

      expect(authService.isAuthenticated, isTrue);
      expect(authService.currentUser?.fullName, testUserFullName);
      expect(await storage.readToken(), validToken);

      final loginBody = recorded
          .firstWhere((r) => r.url.path == '/auth/login')
          .body;
      final decoded = jsonDecode(loginBody) as Map<String, dynamic>;
      expect(decoded['email'], testUserEmail);
      expect(decoded['remember_me'], isTrue);
      expect(
        recorded.where((r) => r.url.path == '/auth/me'),
        isNotEmpty,
      );
    });

    testWidgets('login displays API error for invalid credentials', (
      tester,
    ) async {
      final storage = InMemoryTokenStorage();
      final client = buildMockBackend();
      final authService = AuthService(client: client, tokenStorage: storage);
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService, backendClient: client);

      await fillLogin(tester, password: 'WrongPass9');
      await tapButton(tester, 'Login');

      expect(find.text('Invalid email or password.'), findsOneWidget);
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(authService.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
    });

    testWidgets('login displays network error when backend is unreachable', (
      tester,
    ) async {
      final client = MockClient((_) async {
        throw http.ClientException('Connection refused');
      });
      final authService = AuthService(
        client: client,
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService, backendClient: client);

      await fillLogin(tester);
      await tapButton(tester, 'Login');

      expect(
        find.textContaining('Unable to reach the authentication server'),
        findsOneWidget,
      );
      expect(authService.isAuthenticated, isFalse);
    });

    testWidgets('registration calls API and navigates to login with success notice', (
      tester,
    ) async {
      final recorded = <http.Request>[];
      final authService = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService);
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      await fillRegistration(tester, email: 'Ada@Example.com');
      await tester.tap(
        find.textContaining('I agree to the Terms and Conditions'),
      );
      await tester.pumpAndSettle();
      await tapButton(tester, 'Create Account');

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(
        find.text('Account created successfully. Please sign in.'),
        findsOneWidget,
      );
      expect(authService.isAuthenticated, isFalse);

      final request = recorded.singleWhere((r) => r.url.path == '/auth/register');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['full_name'], 'Ada Lovelace');
      expect(body['email'], 'ada@example.com');
      expect(body['accepted_terms'], isTrue);
    });

    testWidgets('registration displays API conflict error', (tester) async {
      final authService = AuthService(
        client: buildMockBackend(registrationConflict: true),
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService);
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      await fillRegistration(tester);
      await tester.tap(
        find.textContaining('I agree to the Terms and Conditions'),
      );
      await tester.pumpAndSettle();
      await tapButton(tester, 'Create Account');

      expect(
        find.text('An account with this email already exists.'),
        findsOneWidget,
      );
      expect(find.text('Welcome Back'), findsNothing);
    });

    testWidgets('forgot password shows generic response and reset flow works', (
      tester,
    ) async {
      final recorded = <http.Request>[];
      final authService = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService);

      await tester.tap(find.text('Forgot Password?'));
      await tester.pumpAndSettle();
      expect(find.text('Reset Password'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'user@example.com',
      );
      await tapButton(tester, 'Request Reset');

      expect(find.textContaining('If an account exists'), findsOneWidget);
      expect(find.textContaining('no email was sent'), findsOneWidget);
      expect(
        recorded.where((r) => r.url.path == '/auth/forgot-password'),
        hasLength(1),
      );

      // Reset with a token (no SMTP is configured in this environment).
      await tester.ensureVisible(find.text('I Already Have a Reset Token'));
      await tester.tap(find.text('I Already Have a Reset Token'));
      await tester.pumpAndSettle();
      expect(find.text('Set a New Password'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), validResetToken);
      await tester.enterText(find.byType(TextFormField).at(1), 'NewerPass2');
      await tester.enterText(find.byType(TextFormField).at(2), 'NewerPass2');
      await tapButton(tester, 'Reset Password');

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(
        find.textContaining('Password has been reset successfully'),
        findsOneWidget,
      );
    });
  });

  group('Session management and navigation protection', () {
    testWidgets('restores a valid session from secure storage on startup', (
      tester,
    ) async {
      final recorded = <http.Request>[];
      final storage = InMemoryTokenStorage();
      await storage.writeToken(validToken);
      final authService = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: storage,
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService);

      expect(find.text('Banking Security Intelligence'), findsOneWidget);
      expect(authService.isAuthenticated, isTrue);
      expect(authService.currentUser?.email, testUserEmail);
      expect(recorded.where((r) => r.url.path == '/auth/me'), hasLength(1));
    });

    testWidgets('expired or revoked stored token is cleared and login is shown', (
      tester,
    ) async {
      final recorded = <http.Request>[];
      final storage = InMemoryTokenStorage();
      await storage.writeToken('expired-token');
      final authService = AuthService(
        client: buildMockBackend(recorded: recorded),
        tokenStorage: storage,
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService);

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Banking Security Intelligence'), findsNothing);
      expect(authService.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
      expect(recorded.where((r) => r.url.path == '/auth/me'), hasLength(1));
    });

    testWidgets('unauthenticated users cannot reach protected workspace screens', (
      tester,
    ) async {
      final authService = AuthService(
        client: buildMockBackend(),
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService);

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Dashboard'), findsNothing);
      expect(find.text('Scan History'), findsNothing);
      expect(find.text('Analytics'), findsNothing);
      expect(find.textContaining('Open Workspace'), findsNothing);
    });

    testWidgets('logout calls API, clears credentials, and returns to login', (
      tester,
    ) async {
      final recorded = <http.Request>[];
      final storage = InMemoryTokenStorage();
      await storage.writeToken(validToken);
      final client = buildMockBackend(recorded: recorded);
      final authService = AuthService(client: client, tokenStorage: storage);
      addTearDown(authService.dispose);

      await pumpApp(tester, authService: authService, backendClient: client);
      expect(find.text('Banking Security Intelligence'), findsOneWidget);

      await tester.tap(find.byTooltip('Account & Logout'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Logout'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(authService.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);

      final logoutRequest = recorded.singleWhere(
        (r) => r.url.path == '/auth/logout',
      );
      expect(logoutRequest.headers['Authorization'], 'Bearer $validToken');
    });
  });

  group('Responsive layouts', () {
    testWidgets('auth flow renders on mobile without overflow', (tester) async {
      final authService = AuthService(
        client: buildMockBackend(),
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(
        tester,
        authService: authService,
        size: const Size(400, 860),
      );

      expect(find.text('CyberShield AI'), findsOneWidget);
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(find.text('Create Account'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('desktop auth layout renders brand panel without overflow', (
      tester,
    ) async {
      final authService = AuthService(
        client: buildMockBackend(),
        tokenStorage: InMemoryTokenStorage(),
      );
      addTearDown(authService.dispose);

      await pumpApp(
        tester,
        authService: authService,
        size: const Size(1400, 950),
      );
      expect(find.text('AI-Powered Banking\nThreat Intelligence'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mobile authenticated dashboard renders without overflow', (
      tester,
    ) async {
      final storage = InMemoryTokenStorage();
      await storage.writeToken(validToken);
      final client = buildMockBackend();
      final authService = AuthService(client: client, tokenStorage: storage);
      addTearDown(authService.dispose);

      await pumpApp(
        tester,
        authService: authService,
        backendClient: client,
        size: const Size(400, 860),
      );
      expect(find.text('Banking Security Intelligence'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

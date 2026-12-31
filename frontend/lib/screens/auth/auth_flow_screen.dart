import 'package:material_ui/material_ui.dart';

import '../../services/auth_service.dart';
import '../../widgets/auth_widgets.dart';
import 'forgot_password_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'reset_password_screen.dart';

enum _AuthView { login, register, forgotPassword, resetPassword }

class AuthFlowScreen extends StatefulWidget {
  final AuthService authService;

  const AuthFlowScreen({
    super.key,
    required this.authService,
  });

  @override
  State<AuthFlowScreen> createState() => _AuthFlowScreenState();
}

class _AuthFlowScreenState extends State<AuthFlowScreen> {
  _AuthView _currentView = _AuthView.login;
  String? _loginNotice;

  void _showLogin({String? notice}) {
    setState(() {
      _currentView = _AuthView.login;
      _loginNotice = notice;
    });
  }

  void _showRegister() {
    setState(() {
      _currentView = _AuthView.register;
      _loginNotice = null;
    });
  }

  void _showForgotPassword() {
    setState(() {
      _currentView = _AuthView.forgotPassword;
      _loginNotice = null;
    });
  }

  void _showResetPassword() {
    setState(() {
      _currentView = _AuthView.resetPassword;
      _loginNotice = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget activeForm = switch (_currentView) {
      _AuthView.login => LoginScreen(
          key: const ValueKey('login_view'),
          authService: widget.authService,
          onNavigateToRegister: _showRegister,
          onNavigateToForgotPassword: _showForgotPassword,
          initialNotice: _loginNotice,
        ),
      _AuthView.register => RegisterScreen(
          key: const ValueKey('register_view'),
          authService: widget.authService,
          onNavigateToLogin: _showLogin,
        ),
      _AuthView.forgotPassword => ForgotPasswordScreen(
          key: const ValueKey('forgot_password_view'),
          authService: widget.authService,
          onNavigateToLogin: _showLogin,
          onNavigateToResetPassword: _showResetPassword,
        ),
      _AuthView.resetPassword => ResetPasswordScreen(
          key: const ValueKey('reset_password_view'),
          authService: widget.authService,
          onNavigateToLogin: _showLogin,
        ),
    };

    return AuthScaffold(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final slideAnimation = Tween<Offset>(
            begin: const Offset(0.04, 0),
            end: Offset.zero,
          ).animate(animation);
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: slideAnimation,
              child: child,
            ),
          );
        },
        child: activeForm,
      ),
    );
  }
}

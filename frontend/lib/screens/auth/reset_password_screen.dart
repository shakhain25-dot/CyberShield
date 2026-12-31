import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../models/auth_models.dart';
import '../../services/auth_service.dart';
import '../../widgets/auth_widgets.dart';

class ResetPasswordScreen extends StatefulWidget {
  final AuthService authService;
  final void Function({String? notice}) onNavigateToLogin;
  final String? initialToken;

  const ResetPasswordScreen({
    super.key,
    required this.authService,
    required this.onNavigateToLogin,
    this.initialToken,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _tokenController;
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tokenController = TextEditingController(text: widget.initialToken ?? '');
  }

  @override
  void dispose() {
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateToken(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your password reset token.';
    }
    if (trimmed.length < 16) {
      return 'This reset token looks too short.';
    }
    return null;
  }

  Future<void> _submitReset() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final message = await widget.authService.resetPassword(
        ResetPasswordRequest(
          token: _tokenController.text.trim(),
          newPassword: _passwordController.text,
        ),
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      widget.onNavigateToLogin(notice: message);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isSubmitting = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to reset password: $error';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Set a New Password',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Paste the reset token from your administrator (or server log) and choose a new password.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          if (_errorMessage != null) ...[
            AuthStatusBanner(
              type: AuthBannerType.error,
              message: _errorMessage!,
            ),
            const SizedBox(height: 16),
          ],
          AuthTextField(
            controller: _tokenController,
            label: 'Reset Token',
            hint: 'Paste your reset token',
            prefixIcon: Icons.key_rounded,
            enabled: !_isSubmitting,
            validator: _validateToken,
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _passwordController,
            label: 'New Password',
            hint: 'Create a strong password',
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: _obscurePassword,
            enabled: !_isSubmitting,
            autofillHints: const [AutofillHints.newPassword],
            validator: AuthValidators.validateRegistrationPassword,
            onChanged: (_) => setState(() {}),
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              onPressed: _isSubmitting
                  ? null
                  : () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.muted,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 10),
          PasswordStrengthIndicator(password: _passwordController.text),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _confirmPasswordController,
            label: 'Confirm New Password',
            hint: 'Re-enter your new password',
            prefixIcon: Icons.lock_reset_rounded,
            obscureText: _obscureConfirmPassword,
            enabled: !_isSubmitting,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            validator: (value) => AuthValidators.validateConfirmPassword(
              value,
              _passwordController.text,
            ),
            onFieldSubmitted: (_) => _submitReset(),
            suffixIcon: IconButton(
              tooltip:
                  _obscureConfirmPassword ? 'Show password' : 'Hide password',
              onPressed: _isSubmitting
                  ? null
                  : () {
                      setState(
                        () =>
                            _obscureConfirmPassword = !_obscureConfirmPassword,
                      );
                    },
              icon: Icon(
                _obscureConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.muted,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Reset Password',
            loadingLabel: 'Resetting...',
            isLoading: _isSubmitting,
            onPressed: _submitReset,
            icon: Icons.lock_open_rounded,
          ),
          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              onPressed: _isSubmitting ? null : () => widget.onNavigateToLogin(),
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text(
                'Return to Login',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.blue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

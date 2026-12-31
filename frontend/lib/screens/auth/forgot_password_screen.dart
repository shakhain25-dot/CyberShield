import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../models/auth_models.dart';
import '../../services/auth_service.dart';
import '../../widgets/auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final AuthService authService;
  final VoidCallback onNavigateToLogin;
  final VoidCallback? onNavigateToResetPassword;

  const ForgotPasswordScreen({
    super.key,
    required this.authService,
    required this.onNavigateToLogin,
    this.onNavigateToResetPassword,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();

  bool _isSubmitting = false;
  String? _successMessage;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submitResetRequest() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final message = await widget.authService.sendPasswordReset(
        ForgotPasswordRequest(email: _emailController.text.trim()),
      );
      if (!mounted) return;
      setState(() {
        _successMessage = message;
        _isSubmitting = false;
      });
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isSubmitting = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to request a password reset: $error';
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
            'Reset Password',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Enter your account email to request a password reset.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          if (_successMessage != null) ...[
            AuthStatusBanner(
              type: AuthBannerType.success,
              message: _successMessage!,
            ),
            const SizedBox(height: 16),
          ],
          if (_errorMessage != null) ...[
            AuthStatusBanner(
              type: AuthBannerType.error,
              message: _errorMessage!,
            ),
            const SizedBox(height: 16),
          ],
          AuthTextField(
            controller: _emailController,
            label: 'Email Address',
            hint: 'you@example.com',
            prefixIcon: Icons.email_outlined,
            enabled: !_isSubmitting,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            validator: AuthValidators.validateEmail,
            onFieldSubmitted: (_) => _submitResetRequest(),
          ),
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Request Reset',
            loadingLabel: 'Requesting...',
            isLoading: _isSubmitting,
            onPressed: _submitResetRequest,
            icon: Icons.send_rounded,
          ),
          if (widget.onNavigateToResetPassword != null) ...[
            const SizedBox(height: 10),
            Center(
              child: TextButton.icon(
                onPressed: _isSubmitting
                    ? null
                    : widget.onNavigateToResetPassword,
                icon: const Icon(Icons.key_rounded, size: 16),
                label: const Text(
                  'I Already Have a Reset Token',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.green,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: _isSubmitting ? null : widget.onNavigateToLogin,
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

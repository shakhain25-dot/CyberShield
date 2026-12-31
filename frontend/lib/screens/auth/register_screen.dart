import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../models/auth_models.dart';
import '../../services/auth_service.dart';
import '../../widgets/auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  final AuthService authService;
  final void Function({String? notice}) onNavigateToLogin;

  const RegisterScreen({
    super.key,
    required this.authService,
    required this.onNavigateToLogin,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_acceptedTerms);

    if (!formValid || !_acceptedTerms) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final message = await widget.authService.register(
        RegisterRequest(
          fullName: _fullNameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          acceptedTerms: _acceptedTerms,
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
        _errorMessage = 'Unable to create account: $error';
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
            'Create Account',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Register to start protecting your digital banking activity.',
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
            controller: _fullNameController,
            label: 'Full Name',
            hint: 'Alex Rivera',
            prefixIcon: Icons.person_outline_rounded,
            enabled: !_isSubmitting,
            keyboardType: TextInputType.name,
            autofillHints: const [AutofillHints.name],
            validator: AuthValidators.validateFullName,
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _emailController,
            label: 'Email Address',
            hint: 'you@example.com',
            prefixIcon: Icons.email_outlined,
            enabled: !_isSubmitting,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: AuthValidators.validateEmail,
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _passwordController,
            label: 'Password',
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
            label: 'Confirm Password',
            hint: 'Re-enter your password',
            prefixIcon: Icons.lock_reset_rounded,
            obscureText: _obscureConfirmPassword,
            enabled: !_isSubmitting,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            validator: (value) => AuthValidators.validateConfirmPassword(
              value,
              _passwordController.text,
            ),
            onFieldSubmitted: (_) => _submitRegister(),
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
          const SizedBox(height: 12),
          InkWell(
            onTap: _isSubmitting
                ? null
                : () {
                    setState(() {
                      _acceptedTerms = !_acceptedTerms;
                      if (_acceptedTerms) {
                        _showTermsError = false;
                      }
                    });
                  },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 22,
                    width: 22,
                    child: Checkbox(
                      value: _acceptedTerms,
                      onChanged: _isSubmitting
                          ? null
                          : (value) {
                              setState(() {
                                _acceptedTerms = value ?? false;
                                if (_acceptedTerms) {
                                  _showTermsError = false;
                                }
                              });
                            },
                      activeColor: AppColors.green,
                      checkColor: AppColors.background,
                      side: BorderSide(
                        color: _showTermsError
                            ? AppColors.red
                            : AppColors.border,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'I agree to the Terms and Conditions and understand this is an academic security prototype.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showTermsError) ...[
            const SizedBox(height: 4),
            const Text(
              'You must accept the Terms and Conditions to continue.',
              style: TextStyle(color: AppColors.red, fontSize: 11),
            ),
          ],
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Create Account',
            loadingLabel: 'Creating Account...',
            isLoading: _isSubmitting,
            onPressed: _submitRegister,
            icon: Icons.person_add_alt_1_rounded,
          ),
          const SizedBox(height: 18),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Already have an account? ',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => widget.onNavigateToLogin(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.green,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Login',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

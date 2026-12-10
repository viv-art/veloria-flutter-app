import 'package:flutter/material.dart';
import 'package:mia/features/authentication/data/auth_service.dart';
import 'package:mia/features/authentication/screens/signup/signup_screen.dart';
import 'package:mia/features/authentication/screens/widgets/auth_widgets.dart';
import 'package:mia/features/buyer/buyer_main_screen.dart';
import 'package:mia/features/seller/seller_home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.role = UserRole.buyer});

  /// Which account type this screen opens on. Buyer is the default.
  final UserRole role;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  late UserRole _role = widget.role;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future _logIn() async {
    setState(() => _error = null);

    if (!_formKey.currentState!.validate()) return;

    final error = await AuthService.logIn(
      email: _email.text,
      password: _password.text,
      role: _role,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _error = error);
      return;
    }

    // Send buyers to the new navigation controller.
    // Sellers continue to their existing homepage.
    final Widget home = _role == UserRole.buyer
        ? const BuyerMainScreen()
        : const SellerHomeScreen();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => home),
          (route) => false,
    );
  }

  void _goToSignUp() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => SignupScreen(role: _role)),
    );
  }

  void _switchRole() {
    setState(() {
      _role = _role.other;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isBuyer = _role == UserRole.buyer;

    return AuthBackground(
      child: GlassCard(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Welcome to the ${_role.label}'s page",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  height: 1.15,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                isBuyer
                    ? 'Log in to find pre-loved fashion you will love.'
                    : 'Log in to manage your listings and sales.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ),

              const AuthLabel('Email address'),

              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: glassField(
                  hint: 'you@example.com',
                  icon: Icons.mail_outline,
                ),
                validator: validateEmail,
              ),

              const AuthLabel('Password'),

              TextFormField(
                controller: _password,
                obscureText: _hidePassword,
                style: const TextStyle(color: Colors.white),
                decoration: glassField(
                  hint: 'Enter password',
                  icon: Icons.lock_outline,
                  suffix: IconButton(
                    icon: Icon(
                      _hidePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Colors.white70,
                    ),
                    onPressed: () {
                      setState(() {
                        _hidePassword = !_hidePassword;
                      });
                    },
                  ),
                ),
                validator: (value) =>
                (value == null || value.isEmpty)
                    ? 'Enter your password'
                    : null,
              ),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _showForgotPasswordSheet,
                  child: Text(
                    'Forgot password?',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ),

              if (_error != null) AuthErrorBanner(_error!),

              const SizedBox(height: 16),

              AuthPrimaryButton(
                text: 'Log in as a ${_role.label.toLowerCase()}',
                onPressed: _logIn,
              ),

              const SizedBox(height: 24),

              const SocialLoginRow(),

              const SizedBox(height: 20),

              AuthSwitchRow(
                prompt: "Don't have an account?",
                action: 'Sign up',
                onTap: _goToSignUp,
              ),

              AuthSwitchRow(
                prompt: isBuyer ? 'Selling on Veloria?' : 'Looking to buy?',
                action: isBuyer
                    ? 'Log in as a seller'
                    : 'Log in as a buyer',
                onTap: _switchRole,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showForgotPasswordSheet() {
    final emailController = TextEditingController();
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Color(0xFF1C1C1C),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Forgot Password?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Enter the email address associated with your account. '
                          'We will send you a link to reset your password.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 22),
                    TextField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Enter your email address',
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon: const Icon(
                          Icons.email_outlined,
                          color: Colors.white70,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.08),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoading
                            ? null
                            : () async {
                          final email = emailController.text.trim();

                          if (email.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter your email address.',
                                ),
                              ),
                            );
                            return;
                          }

                          setSheetState(() {
                            isLoading = true;
                          });

                          final error =
                          await AuthService.resetPassword(
                            email: email,
                          );

                          if (!sheetContext.mounted) return;

                          setSheetState(() {
                            isLoading = false;
                          });

                          if (error != null) {
                            ScaffoldMessenger.of(sheetContext)
                                .showSnackBar(
                              SnackBar(content: Text(error)),
                            );
                            return;
                          }

                          Navigator.pop(sheetContext);

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'If an account matches that email, '
                                    'you will receive a password reset link.',
                              ),
                            ),
                          );
                        },
                        child: isLoading
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                            : const Text('Send Reset Link'),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

}
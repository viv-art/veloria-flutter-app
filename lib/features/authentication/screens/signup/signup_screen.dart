import 'package:flutter/material.dart';
import 'package:mia/features/authentication/data/auth_service.dart';
import 'package:mia/features/authentication/screens/login/login_screen.dart';
import 'package:mia/features/authentication/screens/widgets/auth_widgets.dart';
import 'package:mia/features/buyer/buyer_home_screen.dart';
import 'package:mia/features/seller/seller_home_screen.dart';
import '../../../buyer/buyer_main_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.role = UserRole.buyer});

  /// Which account type this screen opens on. Buyer is the default.
  final UserRole role;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  late UserRole _role = widget.role;
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _agreed = false;
  bool _termsError = false;
  String? _error;

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future _signUp() async {
    setState(() => _error = null);

    final formOk = _formKey.currentState!.validate();

    if (!_agreed) {
      setState(() => _termsError = true);
    }

    if (!formOk || !_agreed) return;

    final error = await AuthService.signUp(
      email: _email.text,
      password: _password.text,
      role: _role,
      fullName: _role == UserRole.buyer ? _fullName.text.trim() : null,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _error = error);
      return;
    }

    final Widget home = _role == UserRole.buyer
        ? const BuyerMainScreen()
        : const SellerHomeScreen();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => home),
      (route) => false,
    );
  }

  void _goToLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => LoginScreen(role: _role)),
    );
  }

  void _switchRole() {
    setState(() {
      _role = _role.other;
      _error = null;
    });
  }

  void _toggleAgreed() {
    setState(() {
      _agreed = !_agreed;
      if (_agreed) _termsError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isBuyer = _role == UserRole.buyer;
    final accent = const TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      decorationColor: Colors.white,
    );

    return AuthBackground(
      child: GlassCard(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Create your ${_role.label.toLowerCase()} account',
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
                    ? 'Sign up to start shopping pre-loved fashion.'
                    : 'Sign up to start selling what you no longer wear.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.75)),
              ),
              if (isBuyer) ...[
                const AuthLabel('Full Name'),
                TextFormField(
                  controller: _fullName,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: Colors.white),
                  decoration: glassField(
                    hint: 'Enter your full name',
                    icon: Icons.person_outline,
                  ),
                  validator: (value) {
                    if (_role != UserRole.buyer) return null;

                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your full name';
                    }

                    if (value.trim().length < 2) {
                      return 'Please enter a valid name';
                    }

                    return null;
                  },
                ),
              ],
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
              const AuthLabel('New password'),
              TextFormField(
                controller: _password,
                obscureText: _hidePassword,
                style: const TextStyle(color: Colors.white),
                decoration: glassField(
                  hint: 'At least 6 characters',
                  icon: Icons.lock_outline,
                  suffix: IconButton(
                    icon: Icon(
                      _hidePassword ? Icons.visibility_off : Icons.visibility,
                      color: Colors.white70,
                    ),
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Enter a password';
                  if (value.length < 6) return 'Use at least 6 characters';
                  return null;
                },
              ),
              const AuthLabel('Confirm password'),
              TextFormField(
                controller: _confirm,
                obscureText: _hideConfirm,
                style: const TextStyle(color: Colors.white),
                decoration: glassField(
                  hint: 'Re-enter password',
                  icon: Icons.lock_outline,
                  suffix: IconButton(
                    icon: Icon(
                      _hideConfirm ? Icons.visibility_off : Icons.visibility,
                      color: Colors.white70,
                    ),
                    onPressed: () =>
                        setState(() => _hideConfirm = !_hideConfirm),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Re-enter your password';
                  }
                  if (value != _password.text) return 'Passwords do not match';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreed,
                    onChanged: (_) => _toggleAgreed(),
                    activeColor: kAuthAccent,
                    checkColor: Colors.white,
                    side: const BorderSide(color: Colors.white70, width: 1.5),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: GestureDetector(
                      onTap: _toggleAgreed,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13,
                            ),
                            children: [
                              const TextSpan(text: 'I agree to the '),
                              TextSpan(
                                  text: 'Terms & Conditions', style: accent),
                              const TextSpan(text: ' and '),
                              TextSpan(text: 'Privacy Policy', style: accent),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_termsError)
                const Padding(
                  padding: EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    'Please agree to the Terms & Conditions and Privacy Policy to sign up',
                    style: TextStyle(color: Color(0xFFFF3B30), fontSize: 12),
                  ),
                ),
              if (_error != null) AuthErrorBanner(_error!),
              const SizedBox(height: 16),
              AuthPrimaryButton(
                text: 'Sign up as a ${_role.label.toLowerCase()}',
                onPressed: _signUp,
              ),
              const SizedBox(height: 24),
              const SocialLoginRow(),
              const SizedBox(height: 20),
              AuthSwitchRow(
                prompt: 'Already have an account?',
                action: 'Log in',
                onTap: _goToLogin,
              ),
              AuthSwitchRow(
                prompt:
                    isBuyer ? 'Want to sell on Veloria?' : 'Looking to buy?',
                action: isBuyer ? 'Sign up as a seller' : 'Sign up as a buyer',
                onTap: _switchRole,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

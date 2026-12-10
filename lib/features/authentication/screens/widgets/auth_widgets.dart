import 'dart:ui';

import 'package:flutter/material.dart';

/// Change these two colours to restyle every login / sign-up screen at once.
const Color kAuthAccent = Color(0xFF143601); // main button colour
const Color kAuthDark = Color(0xFF143601); // spare dark colour

/// Colour used for every error (field messages, error box, terms warning).
const Color _errorColor = Color(0xFFFF3B30);

/// Soft white used for secondary text and links ("or continue with", etc.).
Color get _softWhite => Colors.white.withValues(alpha: 0.8);

/// Shared email check used by both the login and sign-up forms.
String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Enter your email';
  final looksValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  if (!looksValid) return 'Enter a valid email address';
  return null;
}

/// Full-screen photo background + a centred, scrollable area for the card.
class AuthBackground extends StatelessWidget {
  const AuthBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // The background photo. If the file is missing, the green gradient
          // below is shown instead.
          Image.asset(
            'assets/images/on_boarding_images/onboarding1.jpeg',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0B1F00), Color(0xFF2E6B10), Color(0xFF143601)],
                ),
              ),
            ),
          ),
          // Light dark tint only, so the photo still shows through the glass.
          Container(color: Colors.black.withValues(alpha: 0.25)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The frosted-glass card that holds the form.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.22),
                Colors.white.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1.2,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Style for the rounded, glassy text fields.
InputDecoration glassField({
  required String hint,
  required IconData icon,
  Widget? suffix,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(30),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
    prefixIcon: Icon(icon, color: Colors.white70),
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white.withValues(alpha: 0.07),
    contentPadding: const EdgeInsets.symmetric(vertical: 16),
    errorStyle: const TextStyle(color: _errorColor),
    border: border(Colors.white.withValues(alpha: 0.35)),
    enabledBorder: border(Colors.white.withValues(alpha: 0.35)),
    focusedBorder: border(kAuthAccent, 1.5),
    errorBorder: border(_errorColor),
    focusedErrorBorder: border(_errorColor, 1.5),
  );
}

/// Small label above a field.
class AuthLabel extends StatelessWidget {
  const AuthLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
    );
  }
}

/// The big main button (Log In / Sign Up).
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
  });

  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: kAuthAccent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// Red message box shown when login or sign-up fails.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _errorColor.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _errorColor.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: _errorColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// "or continue with" divider + Google and Facebook buttons.
///
/// The logos come from image files you add yourself:
///   assets/images/social/google.png
///   assets/images/social/facebook.png
/// (and `- assets/images/social/` must be listed in pubspec.yaml).
/// Until those files exist, simple fallback icons are shown instead.
///
/// The buttons themselves are placeholders for now: real Google / Facebook
/// sign-in needs extra setup (Firebase or similar) that comes later.
class SocialLoginRow extends StatelessWidget {
  const SocialLoginRow({super.key});

  void _comingSoon(BuildContext context, String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name sign-in is coming soon')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Divider(color: Colors.white.withValues(alpha: 0.3)),
    );

    return Column(
      children: [
        Row(
          children: [
            line,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'or continue with',
                style: TextStyle(color: _softWhite),
              ),
            ),
            line,
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _SocialButton(
                label: 'Google',
                leading: Image.asset(
                  'assets/images/social/google.png',
                  width: 22,
                  height: 22,
                  errorBuilder: (context, error, stackTrace) => const Text(
                    'G',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                onTap: () => _comingSoon(context, 'Google'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SocialButton(
                label: 'Facebook',
                leading: Image.asset(
                  'assets/images/social/facebook.png',
                  width: 22,
                  height: 22,
                  errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.facebook, color: Colors.white, size: 22),
                ),
                onTap: () => _comingSoon(context, 'Facebook'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.label,
    required this.leading,
    required this.onTap,
  });

  final String label;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: Colors.white.withValues(alpha: 0.08),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}

/// "Don't have an account?  Sign up" style row.
class AuthSwitchRow extends StatelessWidget {
  const AuthSwitchRow({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  final String prompt;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          prompt,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            action,
            style: TextStyle(
              color: _softWhite,
              decoration: TextDecoration.underline,
              decorationColor: _softWhite,
            ),
          ),
        ),
      ],
    );
  }
}

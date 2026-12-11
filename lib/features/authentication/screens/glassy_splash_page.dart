import 'dart:async';
import 'package:flutter/material.dart';
import 'onboarding.dart';
import '../../../web_background.dart';

class GlassySplashPage extends StatefulWidget {
  const GlassySplashPage({super.key});

  @override
  State<GlassySplashPage> createState() => _GlassySplashPageState();
}

class _GlassySplashPageState extends State<GlassySplashPage>
    with SingleTickerProviderStateMixin {
  Timer? _splashTimer;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      setWebBackgroundColor('#EAF2DF');
    });

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0, end: -7),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -7, end: 7),
        weight: 2,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 7, end: -4),
        weight: 2,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -4, end: 2),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 2, end: 0),
        weight: 1,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _shakeController,
        curve: Curves.easeInOut,
      ),
    );

    _splashTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const OnboardingScreen(),
        ),
      );
    });
  }

  void _shakeLogo() {
    if (_shakeController.isAnimating) return;

    _shakeController.forward(from: 0);
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF2DF),
      body: SizedBox.expand(
        child: Center(
          child: GestureDetector(
            onTap: _shakeLogo,
            child: AnimatedBuilder(
              animation: _shakeAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(_shakeAnimation.value, 0),
                  child: child,
                );
              },
              child: _buildClothesHubLogo(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClothesHubLogo() {
    return SizedBox(
      width: 270,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildGlassText(
            'Clothes',
            fontSize: 55,
          ),
          const SizedBox(height: 2),
          _buildGlassText(
            'Hub',
            fontSize: 45,
          ),
        ],
      ),
    );
  }

  Widget _buildGlassText(
    String text, {
    required double fontSize,
  }) {
    return Stack(
      children: [
        Transform.translate(
          offset: const Offset(2, 5),
          child: Text(
            text,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
              color: const Color(0xFF85817C),
            ),
          ),
        ),
        ShaderMask(
          shaderCallback: (bounds) {
            return const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFE8E0D4),
                Color(0xFFB9B1A5),
                Color(0xFFFFFDF7),
                Color(0xFFC7BDAF),
              ],
              stops: [
                0.0,
                0.25,
                0.48,
                0.7,
                1.0,
              ],
            ).createShader(bounds);
          },
          child: Text(
            text,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
              color: Colors.white,
              shadows: const [
                Shadow(
                  color: Colors.white,
                  blurRadius: 3,
                  offset: Offset(-1, -2),
                ),
                Shadow(
                  color: Color(0xFFB5A99A),
                  blurRadius: 8,
                  offset: Offset(2, 3),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

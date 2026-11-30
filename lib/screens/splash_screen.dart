import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'home_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // ننتقل إلى الشاشة الرئيسية بعد لحظة قصيرة.
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavy,
      body: Center(
        child: Image.asset(
          'assets/branding/assistant-engineer-logo.jpg',
          width: 180,
          height: 180,
          // إذا لم يُوجد الملف، تظهر أيقونة بديلة بدل تعطل التطبيق.
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.engineering, size: 120, color: kAmber),
        ),
      ),
    );
  }
}

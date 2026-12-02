import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/brand.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) Navigator.of(context).pushReplacementNamed('/welcome');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: Image.asset(logoAsset, width: 280, semanticLabel: 'شعار مساعد المهندس')),
      );
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Image.asset(logoAsset, width: 240, semanticLabel: 'شعار مساعد المهندس'),
                const SizedBox(height: 16),
                Text('مساعد المهندس', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                const Text('مساعد عربي عملي للطالب والخريج والمهندس المبتدئ', textAlign: TextAlign.center),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () => Navigator.of(context).pushReplacementNamed('/library'),
                  child: const Text('ابدأ الآن'),
                ),
              ]),
            ),
          ),
        ),
      );
}

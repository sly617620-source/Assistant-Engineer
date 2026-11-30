import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

void main() {
  // ProviderScope يتيح Riverpod لكل التطبيق.
  runApp(const ProviderScope(child: MuhandisApp()));
}

class MuhandisApp extends StatelessWidget {
  const MuhandisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مساعد المهندس',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // اللغة العربية تجعل الاتجاه RTL تلقائيًا عبر المكتبات المحلية.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
    );
  }
}

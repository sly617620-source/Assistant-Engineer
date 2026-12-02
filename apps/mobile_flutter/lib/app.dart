import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/block.dart';
import 'screens/detail_screens.dart';
import 'screens/library_screen.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';

class MuhandisApp extends StatelessWidget {
  const MuhandisApp({super.key, this.initialRoute = '/splash', this.locale = const Locale('ar')});
  final String initialRoute;
  final Locale locale;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'مساعد المهندس',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: locale, // العربية تعطي اتجاه RTL تلقائيًا
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        initialRoute: initialRoute,
        onGenerateInitialRoutes: (name) => [_route(RouteSettings(name: name))],
        onGenerateRoute: _route,
      );

  static Route<void> _route(RouteSettings s) {
    final Widget page = switch (s.name) {
      '/splash' => const SplashScreen(),
      '/welcome' => const WelcomeScreen(),
      '/profile' => const ProfileScreen(),
      '/block' when s.arguments is Block => BlockDetailScreen(block: s.arguments! as Block),
      _ => const LibraryScreen(),
    };
    return MaterialPageRoute(builder: (_) => page, settings: s);
  }
}

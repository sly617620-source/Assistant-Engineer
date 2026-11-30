import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muhandis_assistant/screens/library_screen.dart';

void main() {
  testWidgets('البحث يصفّي البلوكات حسب الاسم', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Scaffold(body: LibraryScreen()),
        ),
      ),
    );

    expect(find.text('باب مفرد'), findsOneWidget);
    expect(find.text('نافذة منزلقة'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'نافذة');
    await tester.pump();

    expect(find.text('باب مفرد'), findsNothing);
    expect(find.text('نافذة منزلقة'), findsOneWidget);
  });
}

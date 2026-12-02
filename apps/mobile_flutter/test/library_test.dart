import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muhandis_assistant/app.dart';
import 'package:muhandis_assistant/data/api_client.dart';
import 'package:muhandis_assistant/data/block.dart';
import 'package:muhandis_assistant/providers.dart';

class FakeApi extends ApiClient {
  FakeApi(this.items);
  final List<Block> items;
  @override
  Future<List<Block>> blocks({String query = '', String category = ''}) async => items;
}

const door = Block(
  id: 'blk-door-090', nameAr: 'باب مفرد 90 سم', nameEn: 'Single door 900', category: 'doors',
  tags: ['باب'], unit: 'mm', license: 'PENDING-REVIEW', software: 'AutoCAD', minVersion: '2018',
  version: '0.1.0', views: ['Plan', 'Elevation', 'Section'], isFree: true,
);

Widget app(List<Block> items) => ProviderScope(
      overrides: [apiProvider.overrideWithValue(FakeApi(items))],
      child: const MuhandisApp(initialRoute: '/library'),
    );

void main() {
  testWidgets('المكتبة تعرض البلوك باتجاه RTL وتفتح التفاصيل', (tester) async {
    await tester.pumpWidget(app([door]));
    await tester.pumpAndSettle();
    expect(find.text('باب مفرد 90 سم'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('المكتبة'))), TextDirection.rtl);
    await tester.tap(find.text('باب مفرد 90 سم'));
    await tester.pumpAndSettle();
    expect(find.text('blk-door-090'), findsOneWidget);
  });

  testWidgets('الحالة الفارغة', (tester) async {
    await tester.pumpWidget(app([]));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد نتائج مطابقة'), findsOneWidget);
  });
}

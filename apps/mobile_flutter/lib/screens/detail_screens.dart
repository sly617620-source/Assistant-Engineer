import 'package:flutter/material.dart';

import '../data/block.dart';
import '../widgets/brand.dart';

class BlockDetailScreen extends StatefulWidget {
  const BlockDetailScreen({super.key, required this.block});
  final Block block;
  @override
  State<BlockDetailScreen> createState() => _BlockDetailScreenState();
}

class _BlockDetailScreenState extends State<BlockDetailScreen> {
  late String _view = widget.block.views.first;

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    final rows = {
      'المعرف': b.id,
      'الاسم الإنجليزي': b.nameEn,
      'الوحدة': b.unit,
      'البرنامج': '${b.software} ${b.minVersion}+',
      'الإصدار': b.version,
      'الترخيص': b.license,
      'الوسوم': b.tags.join('، '),
    };
    return Scaffold(
      appBar: AppBar(title: Text(b.nameAr)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 8, children: [
          for (final v in b.views)
            ChoiceChip(label: Text(v), selected: v == _view, onSelected: (_) => setState(() => _view = v)),
        ]),
        const SizedBox(height: 12),
        Container(
          height: 180,
          alignment: Alignment.center,
          color: Colors.white,
          child: Text('لا توجد صورة معاينة بعد ($_view)'),
        ),
        for (final r in rows.entries) ListTile(title: Text(r.key), subtitle: Text(r.value)),
        const FilledButton(onPressed: null, child: Text('التنزيل يتطلب تسجيل الدخول (لم يُنفذ في التطبيق بعد)')),
      ]),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الملف الشخصي')),
        body: const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            UserAvatar(size: 128),
            SizedBox(height: 12),
            Text('زائر'),
          ]),
        ),
      );
}

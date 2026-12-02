import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/block.dart';
import '../providers.dart';
import '../widgets/brand.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});
  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  Timer? _debounce;
  late final _search = TextEditingController(text: ref.read(queryProvider));

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => ref.read(queryProvider.notifier).state = value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final blocks = ref.watch(blocksProvider);
    final category = ref.watch(categoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('المكتبة'), actions: [
        IconButton(
          tooltip: 'الملف الشخصي',
          onPressed: () => Navigator.of(context).pushNamed('/profile'),
          icon: const UserAvatar(size: 32),
        ),
      ]),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _search,
                onChanged: _onSearch,
                decoration: const InputDecoration(labelText: 'ابحث عن بلوك', prefixIcon: Icon(Icons.search)),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                for (final e in categoryNames.entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: category == e.key,
                      onSelected: (_) => ref.read(categoryProvider.notifier).state = e.key,
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: blocks.when(
                loading: () => const Center(child: CircularProgressIndicator(semanticsLabel: 'جارٍ التحميل')),
                error: (e, _) => Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('$e'),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => ref.invalidate(blocksProvider),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ]),
                ),
                data: (items) => items.isEmpty
                    ? const Center(child: Text('لا توجد نتائج مطابقة'))
                    : ListView.builder(
                        itemCount: items.length,
                        itemBuilder: (context, i) {
                          final b = items[i];
                          return Card(
                            child: ListTile(
                              leading: const Icon(Icons.architecture),
                              title: Text(b.nameAr),
                              subtitle: Text(b.nameEn, textDirection: TextDirection.ltr, textAlign: TextAlign.right),
                              trailing: Text(b.isFree ? 'مجاني' : 'مدفوع'),
                              onTap: () => Navigator.of(context).pushNamed('/block', arguments: b),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

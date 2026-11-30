import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/library_providers.dart';
import 'block_detail_screen.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocks = ref.watch(filteredBlocksProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'ابحث عن بلوك، مثل: باب، نافذة، كرسي',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) =>
                ref.read(blockQueryProvider.notifier).state = value,
          ),
        ),
        Expanded(
          child: blocks.isEmpty
              ? const Center(child: Text('لا توجد نتائج مطابقة للبحث'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: blocks.length,
                  itemBuilder: (context, index) {
                    final block = blocks[index];
                    return Card(
                      child: ListTile(
                        title: Text(block.nameAr),
                        subtitle: Text('${block.nameEn} • ${block.category}'),
                        trailing: const Icon(Icons.chevron_left),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BlockDetailScreen(block: block),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

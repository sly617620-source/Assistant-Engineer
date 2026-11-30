import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sample_blocks.dart';
import '../models/block_item.dart';

// نص البحث الحالي.
final blockQueryProvider = StateProvider<String>((ref) => '');

// كل البلوكات المتاحة. لاحقًا تُستبدل ببيانات من الخادم.
final blocksProvider = Provider<List<BlockItem>>((ref) => sampleBlocks);

// البلوكات بعد تطبيق البحث على الاسم العربي والإنجليزي والوسوم.
final filteredBlocksProvider = Provider<List<BlockItem>>((ref) {
  final query = ref.watch(blockQueryProvider).trim().toLowerCase();
  final all = ref.watch(blocksProvider);
  if (query.isEmpty) return all;

  return all.where((block) {
    return block.nameAr.toLowerCase().contains(query) ||
        block.nameEn.toLowerCase().contains(query) ||
        block.tags.any((tag) => tag.toLowerCase().contains(query));
  }).toList();
});

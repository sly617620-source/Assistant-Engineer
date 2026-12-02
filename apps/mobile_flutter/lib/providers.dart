import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/api_client.dart';
import 'data/block.dart';

final apiProvider = Provider<ApiClient>((ref) => ApiClient());
final queryProvider = StateProvider<String>((ref) => '');
final categoryProvider = StateProvider<String>((ref) => '');

/// يعاد الجلب تلقائيًا عند تغير البحث أو التصنيف.
final blocksProvider = FutureProvider.autoDispose<List<Block>>((ref) {
  return ref.watch(apiProvider).blocks(query: ref.watch(queryProvider), category: ref.watch(categoryProvider));
});

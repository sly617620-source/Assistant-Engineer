import 'package:flutter/material.dart';

import '../models/block_item.dart';

class BlockDetailScreen extends StatelessWidget {
  const BlockDetailScreen({super.key, required this.block});

  final BlockItem block;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(block.nameAr)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(block.nameAr, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(block.nameEn),
          const SizedBox(height: 16),
          _InfoRow(label: 'التصنيف', value: block.category),
          _InfoRow(label: 'البرنامج', value: block.software),
          _InfoRow(label: 'الترخيص', value: block.license),
          const SizedBox(height: 12),
          Text('حالات الرؤية', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: block.views.map((v) => Chip(label: Text(v))).toList(),
          ),
          const SizedBox(height: 24),
          // التنزيل يُفعّل بعد ربط الخادم وتوثيق الترخيص.
          FilledButton.icon(
            onPressed: null,
            icon: const Icon(Icons.download),
            label: const Text('تنزيل (يتوفر بعد ربط الخادم)'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

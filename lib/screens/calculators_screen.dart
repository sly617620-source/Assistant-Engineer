import 'package:flutter/material.dart';

// حاسبة تعليمية للمساحة. لا تُستخدم لأي حساب إنشائي.
class CalculatorsScreen extends StatefulWidget {
  const CalculatorsScreen({super.key});

  @override
  State<CalculatorsScreen> createState() => _CalculatorsScreenState();
}

class _CalculatorsScreenState extends State<CalculatorsScreen> {
  final _lengthController = TextEditingController();
  final _widthController = TextEditingController();
  double? _area;

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    super.dispose();
  }

  void _calculate() {
    final length = double.tryParse(_lengthController.text.trim());
    final width = double.tryParse(_widthController.text.trim());
    setState(() {
      _area = (length != null && width != null && length > 0 && width > 0)
          ? length * width
          : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('مساحة مستطيلة', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _lengthController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'الطول بالمتر'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _widthController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'العرض بالمتر'),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _calculate, child: const Text('احسب')),
        const SizedBox(height: 16),
        if (_area != null)
          Text(
            'المساحة: ${_area!.toStringAsFixed(2)} م²',
            style: Theme.of(context).textTheme.titleMedium,
          )
        else
          const Text('أدخل قيمتين موجبتين لإظهار النتيجة.'),
      ],
    );
  }
}

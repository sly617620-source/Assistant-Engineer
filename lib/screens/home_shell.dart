import 'package:flutter/material.dart';

import 'calculators_screen.dart';
import 'library_screen.dart';

// الهيكل الرئيسي: شريط تنقل سفلي بثلاث تبويبات.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['المكتبة', 'الحاسبات', 'حسابي'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: IndexedStack(
        index: _index,
        children: const [
          LibraryScreen(),
          CalculatorsScreen(),
          _ProfilePlaceholder(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.library_books), label: 'المكتبة'),
          NavigationDestination(icon: Icon(Icons.calculate), label: 'الحاسبات'),
          NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
        ],
      ),
    );
  }
}

class _ProfilePlaceholder extends StatelessWidget {
  const _ProfilePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('تسجيل الدخول والبورتفوليو قريبًا'));
  }
}

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../core/app_theme.dart';
import 'activity_screen.dart';
import 'add_transaction_screen.dart';
import 'home_screen.dart';
import 'insights_screen.dart';
import 'settings_screen.dart';
import 'wallets_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.controller});
  final AppController controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selectedIndex = 0;

  Future<void> _addTransaction(String type) async {
    if (widget.controller.wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tambahkan wallet terlebih dahulu.')));
      setState(() => selectedIndex = 3);
      return;
    }
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => AddTransactionScreen(controller: widget.controller, initialType: type),
    ));
    await widget.controller.refresh();
  }

  Future<void> _showAddMenu() async {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Tambah Transaksi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 18),
            _AddChoice(icon: Icons.south_west_rounded, title: 'Pemasukan', subtitle: 'Catat uang yang diterima', color: AppColors.income,
              onTap: () { Navigator.pop(sheetContext); _addTransaction('income'); }),
            _AddChoice(icon: Icons.north_east_rounded, title: 'Pengeluaran', subtitle: 'Catat uang yang digunakan', color: AppColors.expense,
              onTap: () { Navigator.pop(sheetContext); _addTransaction('expense'); }),
            _AddChoice(icon: Icons.swap_horiz_rounded, title: 'Transfer', subtitle: 'Pindahkan saldo antar-wallet', color: AppColors.transfer,
              onTap: () { Navigator.pop(sheetContext); _addTransaction('transfer'); }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(controller: widget.controller, onOpenActivity: () => setState(() => selectedIndex = 1),
        onOpenWallets: () => setState(() => selectedIndex = 3),
        onSettings: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(controller: widget.controller)))),
      ActivityScreen(controller: widget.controller),
      const SizedBox.shrink(),
      WalletsScreen(controller: widget.controller),
      InsightsScreen(controller: widget.controller),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: selectedIndex, children: pages)),
      bottomNavigationBar: _BottomNavigation(
        selectedIndex: selectedIndex,
        onSelect: (index) {
          if (index == 2) { _showAddMenu(); return; }
          setState(() => selectedIndex = index);
        },
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.selectedIndex, required this.onSelect});
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final inactive = dark ? const Color(0xFF9DAABD) : const Color(0xFF7C8796);
    final items = [
      (Icons.home_rounded, 'Beranda'),
      (Icons.receipt_long_rounded, 'Transaksi'),
      (Icons.add_rounded, 'Tambah'),
      (Icons.account_balance_wallet_rounded, 'Dompet'),
      (Icons.insert_chart_rounded, 'Analisis'),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 8, 7, 8),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF192534) : Colors.white,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: .65))),
      ),
      child: Row(
        children: List.generate(items.length, (index) {
          if (index == 2) {
            return Expanded(
              child: InkWell(
                onTap: () => onSelect(index),
                borderRadius: BorderRadius.circular(20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 48, height: 42, decoration: BoxDecoration(
                    color: AppColors.gold, borderRadius: BorderRadius.circular(15),
                    boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: .24), blurRadius: 12, offset: const Offset(0, 4))],
                  ), child: const Icon(Icons.add_rounded, color: AppColors.navyDark, size: 28)),
                  const SizedBox(height: 4),
                  Text('Tambah', style: TextStyle(fontSize: 10, color: inactive, fontWeight: FontWeight.w600)),
                ]),
              ),
            );
          }
          final selected = selectedIndex == index;
          return Expanded(
            child: InkWell(
              onTap: () => onSelect(index),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(items[index].$1, size: 23, color: selected ? AppColors.gold : inactive),
                  const SizedBox(height: 4),
                  Text(items[index].$2, style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? AppColors.gold : inactive)),
                ]),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _AddChoice extends StatelessWidget {
  const _AddChoice({required this.icon, required this.title, required this.subtitle, required this.color, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(vertical: 5),
      leading: Container(width: 48, height: 48, decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(15)),
        child: Icon(icon, color: color)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

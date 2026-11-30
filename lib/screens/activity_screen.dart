import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../widgets/app_widgets.dart';
import 'add_transaction_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.controller});
  final AppController controller;
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String filter = 'all';
  String query = '';

  @override
  Widget build(BuildContext context) {
    final transactions = widget.controller.transactions.where((item) {
      final typeMatch = filter == 'all' || item['type'] == filter;
      final haystack = '${item['category_name'] ?? ''} ${item['note'] ?? ''} ${item['wallet_name'] ?? ''} ${item['source_wallet_name'] ?? ''} ${item['destination_wallet_name'] ?? ''}'.toLowerCase();
      return typeMatch && haystack.contains(query.toLowerCase());
    }).toList();
    final summary = widget.controller.summary;
    return RefreshIndicator(
      onRefresh: widget.controller.refresh,
      child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 25), sliver: SliverList(delegate: SliverChildListDelegate([
          const Text('Transaksi', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text('Kelola seluruh aktivitas keuanganmu.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: _MiniSummary(title: 'Pemasukan', amount: summary['income'] ?? 0, color: AppColors.income, icon: Icons.south_west_rounded)),
            const SizedBox(width: 10),
            Expanded(child: _MiniSummary(title: 'Pengeluaran', amount: summary['expense'] ?? 0, color: AppColors.expense, icon: Icons.north_east_rounded)),
          ]),
          const SizedBox(height: 18),
          TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: const InputDecoration(hintText: 'Cari transaksi...', prefixIcon: Icon(Icons.search_rounded), suffixIcon: Icon(Icons.tune_rounded)),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            _FilterChip(label: 'Semua', selected: filter == 'all', onTap: () => setState(() => filter = 'all')),
            _FilterChip(label: 'Pemasukan', selected: filter == 'income', onTap: () => setState(() => filter = 'income')),
            _FilterChip(label: 'Pengeluaran', selected: filter == 'expense', onTap: () => setState(() => filter = 'expense')),
            _FilterChip(label: 'Transfer', selected: filter == 'transfer', onTap: () => setState(() => filter = 'transfer')),
          ])),
          const SizedBox(height: 12),
          if (transactions.isEmpty)
            const Padding(padding: EdgeInsets.only(top: 80), child: EmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'Transaksi belum ditemukan',
              description: 'Coba ubah filter atau tambahkan transaksi baru.',
            ))
          else
            SoftCard(
              padding: const EdgeInsets.fromLTRB(14, 7, 14, 7),
              child: Column(children: [
                for (var i = 0; i < transactions.length; i++) ...[
                  TransactionTile(transaction: transactions[i], onTap: () => _showDetail(context, transactions[i])),
                  if (i != transactions.length - 1) Divider(height: 1, color: Theme.of(context).dividerColor),
                ],
              ]),
            ),
        ]))),
      ]),
    );
  }

  Future<void> _showDetail(BuildContext context, Map<String, Object?> item) async {
    final type = item['type'] as String;
    final amount = (item['amount'] as num).toInt();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 26),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(type == 'income' ? 'Pemasukan' : type == 'expense' ? 'Pengeluaran' : 'Transfer', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          const SizedBox(height: 12),
          Text(rupiah(amount), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: transactionColor(type))),
          const SizedBox(height: 8),
          Text(type == 'transfer' ? '${item['source_wallet_name']} → ${item['destination_wallet_name']}' : '${item['category_name']} · ${item['wallet_name']}'),
          Text(formatDate(DateTime.parse(item['transaction_date'] as String)), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
          if ((item['note'] as String? ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(item['note'] as String)),
          const SizedBox(height: 16),
          if (type != 'transfer')
            OutlinedButton.icon(onPressed: () async {
              Navigator.pop(sheetContext);
              await Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionScreen(
                controller: widget.controller, initialType: type, initialTransaction: item,
              )));
              await widget.controller.refresh();
            }, icon: const Icon(Icons.edit_rounded), label: const Text('Edit')),
          TextButton.icon(onPressed: () async {
            Navigator.pop(sheetContext);
            final accepted = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
              title: const Text('Hapus transaksi?'), content: const Text('Saldo wallet akan dihitung ulang setelah transaksi dihapus.'),
              actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
                FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus'))],
            ));
            if (accepted == true) {
              await widget.controller.db.deleteTransaction(item['id'] as String);
              await widget.controller.refresh();
            }
          }, icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expense), label: const Text('Hapus Transaksi', style: TextStyle(color: AppColors.expense))),
        ]),
      ),
    );
  }
}

class _MiniSummary extends StatelessWidget {
  const _MiniSummary({required this.title, required this.amount, required this.color, required this.icon});
  final String title; final int amount; final Color color; final IconData icon;
  @override
  Widget build(BuildContext context) => SoftCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Icon(icon, color: color, size: 16), const SizedBox(width: 6), Text(title, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant))]),
    const SizedBox(height: 8), FittedBox(fit: BoxFit.scaleDown, child: Text(rupiah(amount), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15))),
  ]));
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label; final bool selected; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(
    label: Text(label), selected: selected, onSelected: (_) => onTap(), selectedColor: AppColors.gold.withValues(alpha: .22),
    labelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: selected ? AppColors.gold : Theme.of(context).colorScheme.onSurfaceVariant),
    side: BorderSide(color: selected ? AppColors.gold.withValues(alpha: .6) : Theme.of(context).dividerColor),
  ));
}

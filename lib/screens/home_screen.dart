import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../widgets/app_widgets.dart';
import 'add_transaction_screen.dart';
import 'wallets_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller, required this.onOpenActivity, required this.onOpenWallets, required this.onSettings});
  final AppController controller;
  final VoidCallback onOpenActivity;
  final VoidCallback onOpenWallets;
  final VoidCallback onSettings;

  void _showTransaction(BuildContext context, Map<String, Object?> item) {
    final type = item['type'] as String? ?? 'expense';
    final amount = (item['amount'] as num?)?.toInt() ?? 0;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 25),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(type == 'income' ? 'Detail Pemasukan' : type == 'expense' ? 'Detail Pengeluaran' : 'Detail Transfer',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 18),
          Text(rupiah(amount), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: transactionColor(type))),
          const SizedBox(height: 10),
          Text(type == 'transfer' ? '${item['source_wallet_name']} → ${item['destination_wallet_name']}' : '${item['category_name'] ?? '-'} · ${item['wallet_name'] ?? '-'}'),
          if ((item['note'] as String? ?? '').isNotEmpty) ...[
            const SizedBox(height: 8), Text(item['note'] as String, textAlign: TextAlign.center),
          ],
          const SizedBox(height: 22),
          if (type != 'transfer')
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.pop(sheetContext);
                await Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionScreen(
                  controller: controller, initialType: type, initialTransaction: item,
                )));
                await controller.refresh();
              },
              icon: const Icon(Icons.edit_rounded), label: const Text('Edit Transaksi'),
            ),
          TextButton.icon(
            onPressed: () async {
              final confirm = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
                title: const Text('Hapus transaksi?'),
                content: const Text('Transaksi ini akan dihapus dan saldo wallet dihitung ulang.'),
                actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
                  FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus'))],
              ));
              if (confirm == true) {
                await controller.db.deleteTransaction(item['id'] as String);
                await controller.refresh();
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              }
            },
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expense),
            label: const Text('Hapus Transaksi', style: TextStyle(color: AppColors.expense)),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final wallets = controller.wallets;
    final recent = controller.transactions.take(5).toList();
    final income = controller.summary['income'] ?? 0;
    final expense = controller.summary['expense'] ?? 0;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      color: AppColors.gold,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 17, 20, 25),
            sliver: SliverList(delegate: SliverChildListDelegate([
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Selamat datang,', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
                  const SizedBox(height: 3),
                  Text('${controller.userName} 👋', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                ])),
                IconButton.filledTonal(onPressed: onSettings, icon: const Icon(Icons.settings_rounded)),
              ]),
              const SizedBox(height: 20),
              _BalanceCard(
                balance: controller.totalBalance,
                income: income,
                expense: expense,
                hidden: controller.hideBalance,
                onToggle: () => controller.setHideBalance(!controller.hideBalance),
              ),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(child: _QuickAction(icon: Icons.south_west_rounded, label: 'Pemasukan', color: AppColors.income, onTap: () => onAddType(context, 'income'))),
                const SizedBox(width: 10),
                Expanded(child: _QuickAction(icon: Icons.north_east_rounded, label: 'Pengeluaran', color: AppColors.expense, onTap: () => onAddType(context, 'expense'))),
                const SizedBox(width: 10),
                Expanded(child: _QuickAction(icon: Icons.swap_horiz_rounded, label: 'Transfer', color: AppColors.transfer, onTap: () => onAddType(context, 'transfer'))),
              ]),
              const SizedBox(height: 24),
              SectionHeader('Dompet Saya', trailing: 'Lihat Semua', onTrailing: onOpenWallets),
              if (wallets.isEmpty)
                SoftCard(child: Column(children: [
                  const Icon(Icons.account_balance_wallet_outlined, size: 38, color: AppColors.gold),
                  const SizedBox(height: 8),
                  const Text('Belum ada wallet', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('Tambahkan Cash, E-Wallet, atau rekening bank.', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton.icon(onPressed: () => showWalletForm(context, controller), icon: const Icon(Icons.add), label: const Text('Tambah Wallet')),
                ]))
              else
                SizedBox(
                  height: 122,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: wallets.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 11),
                    itemBuilder: (context, index) {
                      final wallet = wallets[index];
                      return _WalletPreview(wallet: wallet, hidden: controller.hideBalance);
                    },
                  ),
                ),
              const SizedBox(height: 23),
              SectionHeader('Ringkasan Bulan Ini'),
              SoftCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(monthLabel(), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
                  const SizedBox(height: 16),
                  _CashFlowBar(label: 'Pemasukan', amount: income, max: income > expense ? income : expense, color: AppColors.income),
                  const SizedBox(height: 13),
                  _CashFlowBar(label: 'Pengeluaran', amount: expense, max: income > expense ? income : expense, color: AppColors.expense),
                  const SizedBox(height: 14),
                  Divider(color: Theme.of(context).dividerColor),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Selisih arus kas', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
                    Text(rupiah(income - expense), style: TextStyle(fontWeight: FontWeight.w900, color: income - expense >= 0 ? AppColors.income : AppColors.expense)),
                  ]),
                ]),
              ),
              const SizedBox(height: 22),
              SectionHeader('Transaksi Terbaru', trailing: 'Lihat Semua', onTrailing: onOpenActivity),
              if (recent.isEmpty)
                SoftCard(child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Column(children: [
                    const Icon(Icons.receipt_long_rounded, size: 35, color: AppColors.gold),
                    const SizedBox(height: 7),
                    const Text('Belum ada transaksi', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Transaksi yang kamu catat akan tampil di sini.', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ]),
                ))
              else
                SoftCard(
                  padding: const EdgeInsets.fromLTRB(14, 7, 14, 7),
                  child: Column(children: [
                    for (var i = 0; i < recent.length; i++) ...[
                      TransactionTile(transaction: recent[i], onTap: () => _showTransaction(context, recent[i])),
                      if (i != recent.length - 1) Divider(height: 1, color: Theme.of(context).dividerColor),
                    ],
                  ]),
                ),
              const SizedBox(height: 18),
              Center(child: Text('KyyWallet  •  Your Money, Your Control.', style: TextStyle(fontSize: 10, color: dark ? Colors.white38 : Colors.black38))),
            ])),
          ),
        ],
      ),
    );
  }

  void onAddType(BuildContext context, String type) {
    if (controller.wallets.isEmpty) {
      showWalletForm(context, controller);
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionScreen(controller: controller, initialType: type)))
      .then((_) => controller.refresh());
  }

}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.income, required this.expense, required this.hidden, required this.onToggle});
  final int balance;
  final int income;
  final int expense;
  final bool hidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF192F4B), Color(0xFF0D1929)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.gold.withValues(alpha: .55), width: .8),
        boxShadow: [BoxShadow(color: AppColors.navy.withValues(alpha: .16), blurRadius: 18, offset: const Offset(0, 9))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Total Saldo', style: TextStyle(color: Color(0xFFCFD8E3), fontSize: 12)),
          IconButton(onPressed: onToggle, visualDensity: VisualDensity.compact, icon: Icon(hidden ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: AppColors.goldLight)),
        ]),
        const SizedBox(height: 1),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(hidden ? '••••••••' : rupiah(balance), style: const TextStyle(color: Colors.white, fontSize: 29, fontWeight: FontWeight.w900, letterSpacing: -.5))),
        const SizedBox(height: 19),
        Row(children: [
          Expanded(child: _BalanceMini(label: 'Pemasukan', amount: income, color: const Color(0xFF55D6A6), icon: Icons.arrow_downward_rounded, hidden: hidden)),
          const SizedBox(width: 12),
          Expanded(child: _BalanceMini(label: 'Pengeluaran', amount: expense, color: const Color(0xFFFF9C9C), icon: Icons.arrow_upward_rounded, hidden: hidden)),
        ]),
      ]),
    );
  }
}

class _BalanceMini extends StatelessWidget {
  const _BalanceMini({required this.label, required this.amount, required this.color, required this.icon, required this.hidden});
  final String label;
  final int amount;
  final Color color;
  final IconData icon;
  final bool hidden;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(icon, color: color, size: 14), const SizedBox(width: 5), Text(label, style: const TextStyle(color: Color(0xFFD5DDE7), fontSize: 10))]),
        const SizedBox(height: 7),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(hidden ? '••••••' : rupiah(amount), style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w800))),
      ]),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
        child: Column(children: [IconBubble(icon: icon, color: color, size: 39), const SizedBox(height: 7),
          Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700), textAlign: TextAlign.center)],
        ),
      )),
    );
  }
}

class _WalletPreview extends StatelessWidget {
  const _WalletPreview({required this.wallet, required this.hidden});
  final Map<String, Object?> wallet;
  final bool hidden;
  @override
  Widget build(BuildContext context) {
    final type = wallet['type'] as String? ?? 'cash';
    final color = type == 'bank' ? const Color(0xFF5687B7) : (type == 'ewallet' ? const Color(0xFF8B73C7) : AppColors.gold);
    return Container(
      width: 158,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(children: [IconBubble(icon: iconForKey(wallet['icon'] as String?), color: color, size: 34), const Spacer(),
          Text(type == 'cash' ? 'CASH' : type == 'bank' ? 'BANK' : 'E-WALLET', style: TextStyle(fontSize: 8, letterSpacing: .7, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.onSurfaceVariant))]),
        Text(wallet['name'] as String? ?? '-', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(hidden ? '••••••' : rupiah((wallet['balance'] as num?)?.toInt() ?? 0), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))),
      ]),
    );
  }
}

class _CashFlowBar extends StatelessWidget {
  const _CashFlowBar({required this.label, required this.amount, required this.max, required this.color});
  final String label;
  final int amount;
  final int max;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final ratio = max <= 0 ? 0.0 : (amount / max).clamp(0.0, 1.0).toDouble();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        Text(rupiah(amount), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color)),
      ]),
      const SizedBox(height: 7),
      ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: ratio, minHeight: 8, backgroundColor: color.withValues(alpha: .12), color: color)),
    ]);
  }
}

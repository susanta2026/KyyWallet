import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../widgets/app_widgets.dart';
import 'add_transaction_screen.dart';

class WalletsScreen extends StatelessWidget {
  const WalletsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final wallets = controller.wallets;
    final total = controller.totalBalance;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 25), sliver: SliverList(delegate: SliverChildListDelegate([
          Row(children: [
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Dompet Saya', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
              SizedBox(height: 4), Text('Atur semua sumber dana dalam satu tempat.', style: TextStyle(fontSize: 12, color: Colors.grey)),
            ])),
            IconButton.filledTonal(onPressed: () => showWalletForm(context, controller), icon: const Icon(Icons.add_rounded)),
          ]),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF192F4B), Color(0xFF0D1929)]),
              borderRadius: BorderRadius.circular(21), border: Border.all(color: AppColors.gold.withValues(alpha: .45)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Total Saldo Semua Wallet', style: TextStyle(color: Color(0xFFCFD8E3), fontSize: 12)),
              const SizedBox(height: 8),
              Text(controller.hideBalance ? '••••••••' : rupiah(total), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 27)),
              const SizedBox(height: 17),
              Row(children: [
                _WalletTypeStat(title: 'Cash', count: wallets.where((w) => w['type'] == 'cash').length),
                const SizedBox(width: 18),
                _WalletTypeStat(title: 'E-Wallet', count: wallets.where((w) => w['type'] == 'ewallet').length),
                const SizedBox(width: 18),
                _WalletTypeStat(title: 'Bank', count: wallets.where((w) => w['type'] == 'bank').length),
              ]),
            ]),
          ),
          const SizedBox(height: 22),
          SectionHeader('Daftar Wallet', trailing: 'Tambah Baru', onTrailing: () => showWalletForm(context, controller)),
          if (wallets.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 45), child: EmptyState(
              icon: Icons.account_balance_wallet_rounded,
              title: 'Belum ada wallet',
              description: 'Tambahkan dompet tunai, e-wallet, atau rekening bank untuk mulai mencatat keuangan.',
              buttonText: 'Tambah Wallet',
              onPressed: () => showWalletForm(context, controller),
            ))
          else
            ...wallets.map((wallet) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: _WalletListCard(wallet: wallet, hidden: controller.hideBalance,
                onTap: () => _showWalletDetail(context, wallet),
                onEdit: () => showWalletForm(context, controller, wallet: wallet),
                onDeactivate: () => _deactivate(context, wallet)),
            )),
          const SizedBox(height: 10),
          Text('Wallet yang dinonaktifkan tetap tersimpan dalam riwayat transaksi.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11)),
        ]))),
      ]),
    );
  }

  Future<void> _deactivate(BuildContext context, Map<String, Object?> wallet) async {
    final currentBalance = (wallet['balance'] as num?)?.toInt() ?? 0;
    if (currentBalance != 0) {
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: const Text('Saldo wallet belum kosong'),
        content: Text('Pindahkan atau keluarkan sisa saldo ${rupiah(currentBalance)} dari ${wallet['name']} sebelum wallet dinonaktifkan. Ini menjaga total saldo tetap akurat.'),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Mengerti'))],
      ));
      return;
    }
    final accepted = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Nonaktifkan wallet?'),
      content: Text('${wallet['name']} tidak akan muncul di daftar wallet aktif. Riwayat transaksi tetap disimpan.'),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Nonaktifkan'))],
    ));
    if (accepted == true) {
      await controller.db.deactivateWallet(wallet['id'] as String);
      await controller.refresh();
    }
  }

  Future<void> _showWalletDetail(BuildContext context, Map<String, Object?> wallet) async {
    final txns = await controller.db.getTransactions(walletId: wallet['id'] as String);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 25),
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .68,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconBubble(icon: iconForKey(wallet['icon'] as String?), size: 48), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(wallet['name'] as String, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                Text(_walletTypeName(wallet['type'] as String), style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ])),
            ]),
            const SizedBox(height: 18),
            Text('Saldo Saat Ini', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
            const SizedBox(height: 5),
            Text(rupiah((wallet['balance'] as num?)?.toInt() ?? 0), style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
            const SizedBox(height: 20),
            const Text('Riwayat Wallet', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            const SizedBox(height: 8),
            Expanded(child: txns.isEmpty
              ? const Center(child: Text('Belum ada transaksi pada wallet ini.'))
              : ListView.separated(itemCount: txns.length, separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) => TransactionTile(transaction: txns[index], showDate: true, onTap: () {}))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: () async {
                Navigator.pop(sheetContext);
                await Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionScreen(controller: controller, initialType: 'income', initialWalletId: wallet['id'] as String)));
                await controller.refresh();
              }, icon: const Icon(Icons.add), label: const Text('Catat Masuk'))),
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton.icon(onPressed: () async {
                Navigator.pop(sheetContext);
                await Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionScreen(controller: controller, initialType: 'expense', initialWalletId: wallet['id'] as String)));
                await controller.refresh();
              }, icon: const Icon(Icons.remove), label: const Text('Catat Keluar'))),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _WalletTypeStat extends StatelessWidget {
  const _WalletTypeStat({required this.title, required this.count});
  final String title; final int count;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('$count', style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w900, fontSize: 16)),
    Text(title, style: const TextStyle(color: Color(0xFFCFD8E3), fontSize: 10)),
  ]);
}

class _WalletListCard extends StatelessWidget {
  const _WalletListCard({required this.wallet, required this.hidden, required this.onTap, required this.onEdit, required this.onDeactivate});
  final Map<String, Object?> wallet; final bool hidden; final VoidCallback onTap; final VoidCallback onEdit; final VoidCallback onDeactivate;
  @override
  Widget build(BuildContext context) {
    final type = wallet['type'] as String;
    final color = type == 'bank' ? const Color(0xFF5687B7) : type == 'ewallet' ? const Color(0xFF8B73C7) : AppColors.gold;
    return SoftCard(padding: const EdgeInsets.fromLTRB(14, 13, 5, 13), onTap: onTap, child: Row(children: [
      IconBubble(icon: iconForKey(wallet['icon'] as String?), color: color, size: 46),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(wallet['name'] as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        const SizedBox(height: 3),
        Text(_walletTypeName(type), style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ])),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(hidden ? '••••••' : rupiah((wallet['balance'] as num?)?.toInt() ?? 0), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
        const SizedBox(height: 3),
        PopupMenuButton<String>(iconSize: 19, padding: EdgeInsets.zero, onSelected: (v) { if (v == 'edit') onEdit(); if (v == 'off') onDeactivate(); },
          itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit Wallet')), PopupMenuItem(value: 'off', child: Text('Nonaktifkan'))]),
      ]),
    ]));
  }
}

String _walletTypeName(String type) => type == 'cash' ? 'Uang Tunai' : type == 'ewallet' ? 'E-Wallet' : 'Rekening Bank';

Future<void> showWalletForm(BuildContext context, AppController controller, {Map<String, Object?>? wallet}) async {
  final nameController = TextEditingController(text: wallet?['name'] as String? ?? '');
  final institutionController = TextEditingController(text: wallet?['institution'] as String? ?? '');
  final balanceController = TextEditingController(text: wallet == null ? '' : '${wallet['opening_balance'] ?? 0}');
  String type = wallet?['type'] as String? ?? 'cash';
  final formKey = GlobalKey<FormState>();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(builder: (context, setLocal) => AlertDialog(
      title: Text(wallet == null ? 'Tambah Wallet' : 'Edit Wallet', style: const TextStyle(fontWeight: FontWeight.w900)),
      content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: nameController, decoration: const InputDecoration(labelText: 'Nama Wallet', hintText: 'Contoh: Dompet Utama'), validator: (v) => v == null || v.trim().isEmpty ? 'Nama wallet wajib diisi.' : null),
        const SizedBox(height: 13),
        DropdownButtonFormField<String>(value: type, decoration: const InputDecoration(labelText: 'Jenis Wallet'),
          items: const [DropdownMenuItem(value: 'cash', child: Text('Cash / Tunai')), DropdownMenuItem(value: 'ewallet', child: Text('E-Wallet')), DropdownMenuItem(value: 'bank', child: Text('Rekening Bank'))],
          onChanged: (v) => setLocal(() => type = v ?? 'cash')),
        const SizedBox(height: 13),
        TextFormField(controller: institutionController, decoration: const InputDecoration(labelText: 'Institusi (Opsional)', hintText: 'Contoh: DANA, BCA, GoPay')),
        if (wallet == null) ...[
          const SizedBox(height: 13),
          TextFormField(controller: balanceController, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Saldo Awal', prefixText: 'Rp '), validator: (v) => (int.tryParse(v ?? '') ?? 0) < 0 ? 'Saldo tidak valid.' : null),
        ] else ...[
          const SizedBox(height: 10),
          Text('Saldo awal tidak diubah agar riwayat perhitungan tetap konsisten.', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
        FilledButton(onPressed: () async {
          if (!formKey.currentState!.validate()) return;
          if (wallet == null) {
            await controller.db.addWallet(name: nameController.text, type: type, institution: institutionController.text,
              openingBalance: int.tryParse(balanceController.text) ?? 0);
          } else {
            await controller.db.updateWallet({...wallet, 'name': nameController.text.trim(), 'type': type,
              'institution': institutionController.text.trim(), 'icon': type == 'cash' ? 'wallet' : type == 'bank' ? 'account_balance' : 'smartphone'});
          }
          await controller.refresh();
          if (dialogContext.mounted) Navigator.pop(dialogContext);
        }, child: Text(wallet == null ? 'Simpan Wallet' : 'Simpan Perubahan')),
      ],
    )),
  );
  nameController.dispose(); institutionController.dispose(); balanceController.dispose();
}

Future<void> showWalletOverviewDialog(BuildContext context, AppController controller) async {
  await showModalBottomSheet<void>(
    context: context, showDragHandle: true,
    builder: (context) => Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('Wallet Saya', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
      const SizedBox(height: 10),
      for (final wallet in controller.wallets) ListTile(leading: IconBubble(icon: iconForKey(wallet['icon'] as String?)),
        title: Text(wallet['name'] as String), trailing: Text(rupiah((wallet['balance'] as num?)?.toInt() ?? 0), style: const TextStyle(fontWeight: FontWeight.w800))),
      FilledButton.icon(onPressed: () { Navigator.pop(context); showWalletForm(context, controller); }, icon: const Icon(Icons.add), label: const Text('Tambah Wallet')),
    ])),
  );
}

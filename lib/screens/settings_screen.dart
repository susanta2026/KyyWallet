import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 25), children: [
        SoftCard(child: Row(children: [
          Container(width: 54, height: 54, padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(16)),
            child: Image.asset('assets/images/kyywallet_icon.png')),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('KyyWallet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3), Text('Your Money, Your Control.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11)),
          ])),
          const Text('v1.0.0', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppColors.gold)),
        ])),
        const SizedBox(height: 22),
        const _SettingsGroupTitle('Tampilan'),
        SoftCard(padding: EdgeInsets.zero, child: Column(children: [
          SwitchListTile.adaptive(
            value: controller.isDark,
            onChanged: controller.setTheme,
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Mode Gelap', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Gunakan tampilan navy yang nyaman di malam hari.'),
            activeColor: AppColors.gold,
          ),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.visibility_outlined), title: const Text('Sembunyikan Nominal'),
            subtitle: const Text('Samarkan saldo pada dashboard dan wallet.'),
            trailing: Switch(value: controller.hideBalance, onChanged: controller.setHideBalance, activeColor: AppColors.gold)),
        ])),
        const SizedBox(height: 20),
        const _SettingsGroupTitle('Profil Lokal'),
        SoftCard(padding: EdgeInsets.zero, child: ListTile(
          leading: const Icon(Icons.person_outline_rounded), title: const Text('Nama Pengguna'), subtitle: Text(controller.userName),
          trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _editName(context),
        )),
        const SizedBox(height: 20),
        const _SettingsGroupTitle('Data dan Backup'),
        SoftCard(padding: EdgeInsets.zero, child: Column(children: [
          ListTile(leading: const Icon(Icons.backup_outlined, color: AppColors.gold), title: const Text('Backup Data'),
            subtitle: const Text('Buat file backup untuk dipindahkan atau disimpan.'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _exportBackup(context)),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.restore_rounded), title: const Text('Restore Data'),
            subtitle: const Text('Pulihkan data dari file backup KyyWallet.'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _restoreBackup(context)),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.table_view_rounded), title: const Text('Export Transaksi CSV'),
            subtitle: const Text('Buka laporan transaksi di Excel atau aplikasi spreadsheet.'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _exportCsv(context)),
        ])),
        const SizedBox(height: 20),
        const _SettingsGroupTitle('Pengelolaan'),
        SoftCard(padding: EdgeInsets.zero, child: Column(children: [
          ListTile(leading: const Icon(Icons.category_outlined), title: const Text('Kategori Transaksi'), subtitle: const Text('Tambah kategori pemasukan dan pengeluaran.'),
            trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _manageCategories(context)),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.info_outline_rounded), title: const Text('Tentang KyyWallet'), subtitle: const Text('Informasi aplikasi dan kebijakan data.'),
            trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _about(context)),
        ])),
        const SizedBox(height: 18),
        Center(child: Text('Data keuangan tersimpan di perangkat ini.\nKyyWallet tidak menggunakan akun atau sinkronisasi cloud.', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, height: 1.5, color: Theme.of(context).colorScheme.onSurfaceVariant))),
      ]),
    );
  }

  Future<void> _editName(BuildContext context) async {
    final name = TextEditingController(text: controller.userName);
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Nama Pengguna'),
      content: TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Nama')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
        FilledButton(onPressed: () async { await controller.setUserName(name.text); if (dialogContext.mounted) Navigator.pop(dialogContext); }, child: const Text('Simpan'))],
    ));
    name.dispose();
  }

  Future<void> _exportBackup(BuildContext context) async {
    try {
      final data = await controller.db.exportBackup();
      final bytes = Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent('  ').convert(data)));
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Simpan Backup KyyWallet',
        fileName: 'KyyWallet_backup_${DateTime.now().millisecondsSinceEpoch}.json',
        bytes: bytes,
      );
      if (context.mounted && savedUri != null) _showMessage(context, 'Backup berhasil disimpan.');
    } catch (e) {
      if (context.mounted) _showMessage(context, 'Gagal membuat backup: $e');
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    try {
      final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final accepted = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
        title: const Text('Pulihkan Backup?'),
        content: const Text('Data saat ini akan diganti dengan data dari file backup. Sebaiknya buat backup terbaru sebelum melanjutkan.'),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Pulihkan'))],
      ));
      if (accepted != true) return;
      await controller.db.restoreBackup(utf8.decode(bytes));
      await controller.refresh();
      if (context.mounted) _showMessage(context, 'Backup berhasil dipulihkan.');
    } catch (e) {
      if (context.mounted) _showMessage(context, 'Gagal memulihkan backup: $e');
    }
  }

  Future<void> _exportCsv(BuildContext context) async {
    try {
      final rows = await controller.db.getTransactions();
      final buffer = StringBuffer('Tanggal,Jenis,Kategori,Wallet,Wallet Asal,Wallet Tujuan,Nominal,Catatan\n');
      String cell(Object? value) => '\"${(value ?? '').toString().replaceAll('\"', '\"\"')}\"';
      for (final row in rows) {
        final date = DateTime.tryParse(row['transaction_date'] as String? ?? '')?.toIso8601String() ?? '';
        buffer.writeln([
          date, row['type'], row['category_name'], row['wallet_name'], row['source_wallet_name'],
          row['destination_wallet_name'], row['amount'], row['note'],
        ].map(cell).join(','));
      }
      final bytes = Uint8List.fromList(utf8.encode('\uFEFF${buffer.toString()}'));
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Simpan Laporan Transaksi',
        fileName: 'KyyWallet_transactions_${DateTime.now().millisecondsSinceEpoch}.csv',
        bytes: bytes,
      );
      if (context.mounted && savedUri != null) _showMessage(context, 'Laporan CSV berhasil disimpan.');
    } catch (e) {
      if (context.mounted) _showMessage(context, 'Gagal mengekspor transaksi: $e');
    }
  }

  Future<void> _manageCategories(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, showDragHandle: true,
      builder: (sheetContext) => _CategoryManager(controller: controller),
    );
  }

  void _about(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'KyyWallet',
      applicationVersion: '1.0.0',
      applicationLegalese: 'Your Money, Your Control.\nAplikasi pencatatan keuangan pribadi offline.',
      children: const [SizedBox(height: 12), Text('KyyWallet menyimpan data transaksi secara lokal pada perangkat. Tidak ada login email, iklan, atau sinkronisasi cloud.')],
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SettingsGroupTitle extends StatelessWidget {
  const _SettingsGroupTitle(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(left: 3, bottom: 9), child: Text(title.toUpperCase(), style: TextStyle(fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.onSurfaceVariant)));
}

class _CategoryManager extends StatefulWidget {
  const _CategoryManager({required this.controller});
  final AppController controller;
  @override
  State<_CategoryManager> createState() => _CategoryManagerState();
}

class _CategoryManagerState extends State<_CategoryManager> {
  String type = 'expense';
  final name = TextEditingController();

  @override
  void dispose() { name.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final items = widget.controller.categories.where((c) => c['type'] == type).toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 5, 20, MediaQuery.of(context).viewInsets.bottom + 25),
      child: SizedBox(height: MediaQuery.of(context).size.height * .68, child: Column(children: [
        const Text('Kategori Transaksi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 15),
        SegmentedButton<String>(segments: const [ButtonSegment(value: 'income', label: Text('Pemasukan')), ButtonSegment(value: 'expense', label: Text('Pengeluaran'))],
          selected: {type}, onSelectionChanged: (value) => setState(() => type = value.first)),
        const SizedBox(height: 13),
        Row(children: [Expanded(child: TextField(controller: name, decoration: const InputDecoration(hintText: 'Nama kategori'))),
          const SizedBox(width: 8), IconButton.filled(onPressed: () async {
            if (name.text.trim().isEmpty) return;
            await widget.controller.db.addCategory(name: name.text, type: type);
            name.clear(); await widget.controller.refresh(); setState(() {});
          }, icon: const Icon(Icons.add))]),
        const SizedBox(height: 10),
        Expanded(child: ListView.separated(itemCount: items.length, separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) => ListTile(dense: true, leading: Icon(iconForKey(items[index]['icon'] as String?)), title: Text(items[index]['name'] as String)))),
        const SizedBox(height: 8),
        Text('Kategori bawaan tersedia untuk semua pengguna. Kategori yang sudah dipakai dipertahankan pada histori.', style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ])),
    );
  }
}

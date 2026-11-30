import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../widgets/app_widgets.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key, required this.controller, this.initialType = 'expense', this.initialTransaction, this.initialWalletId});
  final AppController controller;
  final String initialType;
  final Map<String, Object?>? initialTransaction;
  final String? initialWalletId;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late String type;
  late DateTime date;
  late TextEditingController amountController;
  late TextEditingController noteController;
  String? walletId;
  String? sourceWalletId;
  String? destinationWalletId;
  String? categoryId;
  bool saving = false;

  bool get isEditing => widget.initialTransaction != null;
  List<Map<String, Object?>> get wallets => widget.controller.wallets;
  List<Map<String, Object?>> get categories => widget.controller.categories.where((c) => c['type'] == type).toList();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTransaction;
    type = initial?['type'] as String? ?? widget.initialType;
    date = DateTime.tryParse(initial?['transaction_date'] as String? ?? '') ?? DateTime.now();
    amountController = TextEditingController(text: initial == null ? '' : '${initial['amount']}');
    noteController = TextEditingController(text: initial?['note'] as String? ?? '');
    walletId = initial?['wallet_id'] as String? ?? widget.initialWalletId ?? (wallets.isNotEmpty ? wallets.first['id'] as String : null);
    categoryId = initial?['category_id'] as String? ?? (categories.isNotEmpty ? categories.first['id'] as String : null);
    sourceWalletId = wallets.isNotEmpty ? wallets.first['id'] as String : null;
    destinationWalletId = wallets.length > 1 ? wallets[1]['id'] as String : null;
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(data: Theme.of(context).copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(primary: AppColors.navy, secondary: AppColors.gold)), child: child!),
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> _save() async {
    final amount = int.tryParse(amountController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (amount <= 0) {
      _message('Masukkan nominal lebih dari nol.');
      return;
    }
    if (type == 'transfer') {
      if (sourceWalletId == null || destinationWalletId == null) {
        _message('Pilih wallet asal dan tujuan.');
        return;
      }
      if (sourceWalletId == destinationWalletId) {
        _message('Wallet asal dan tujuan harus berbeda.');
        return;
      }
    } else {
      if (walletId == null || categoryId == null) {
        _message('Pilih wallet dan kategori terlebih dahulu.');
        return;
      }
    }
    setState(() => saving = true);
    try {
      if (type == 'transfer') {
        await widget.controller.db.addTransfer(
          amount: amount,
          sourceWalletId: sourceWalletId!,
          destinationWalletId: destinationWalletId!,
          date: date,
          note: noteController.text,
        );
      } else if (isEditing) {
        await widget.controller.db.updateMoneyTransaction(
          id: widget.initialTransaction!['id'] as String,
          type: type,
          amount: amount,
          walletId: walletId!,
          categoryId: categoryId!,
          date: date,
          note: noteController.text,
        );
      } else {
        await widget.controller.db.addMoneyTransaction(
          type: type,
          amount: amount,
          walletId: walletId!,
          categoryId: categoryId!,
          date: date,
          note: noteController.text,
        );
      }
      await widget.controller.refresh();
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final isTransfer = type == 'transfer';
    final color = isTransfer ? AppColors.transfer : transactionColor(type);
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Transaksi' : 'Tambah Transaksi'),
        leading: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                _TypeChoice(label: 'Masuk', selected: type == 'income', color: AppColors.income, onTap: isEditing ? null : () => _changeType('income')),
                _TypeChoice(label: 'Keluar', selected: type == 'expense', color: AppColors.expense, onTap: isEditing ? null : () => _changeType('expense')),
                _TypeChoice(label: 'Transfer', selected: type == 'transfer', color: AppColors.transfer, onTap: isEditing ? null : () => _changeType('transfer')),
              ]),
            ),
            const SizedBox(height: 22),
            Text(isTransfer ? 'Nominal Transfer' : type == 'income' ? 'Nominal Pemasukan' : 'Nominal Pengeluaran',
              textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
            const SizedBox(height: 8),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: color),
              decoration: const InputDecoration(hintText: '0', prefixText: 'Rp ', prefixStyle: TextStyle(fontSize: 25, fontWeight: FontWeight.w700), filled: false, border: UnderlineInputBorder()),
            ),
            const SizedBox(height: 25),
            if (!isTransfer) ...[
              _FieldLabel('Kategori'),
              DropdownButtonFormField<String>(
                value: categoryId,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined)),
                hint: const Text('Pilih kategori'),
                items: categories.map((c) => DropdownMenuItem(value: c['id'] as String, child: Text(c['name'] as String))).toList(),
                onChanged: (value) => setState(() => categoryId = value),
              ),
              const SizedBox(height: 17),
              _FieldLabel('Pilih Wallet'),
              DropdownButtonFormField<String>(
                value: walletId,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined)),
                hint: const Text('Pilih wallet'),
                items: wallets.map((w) => DropdownMenuItem(value: w['id'] as String, child: Text('${w['name']}  •  ${rupiah((w['balance'] as num?)?.toInt() ?? 0)}'))).toList(),
                onChanged: (value) => setState(() => walletId = value),
              ),
            ] else ...[
              _FieldLabel('Dari Wallet'),
              DropdownButtonFormField<String>(
                value: sourceWalletId,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.call_made_rounded)),
                items: wallets.map((w) => DropdownMenuItem(value: w['id'] as String, child: Text('${w['name']}  •  ${rupiah((w['balance'] as num?)?.toInt() ?? 0)}'))).toList(),
                onChanged: (value) => setState(() => sourceWalletId = value),
              ),
              const SizedBox(height: 17),
              _FieldLabel('Ke Wallet'),
              DropdownButtonFormField<String>(
                value: destinationWalletId,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.call_received_rounded)),
                items: wallets.where((w) => w['id'] != sourceWalletId).map((w) => DropdownMenuItem(value: w['id'] as String, child: Text(w['name'] as String))).toList(),
                onChanged: (value) => setState(() => destinationWalletId = value),
              ),
            ],
            const SizedBox(height: 17),
            _FieldLabel('Tanggal'),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(15),
              child: InputDecorator(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.calendar_month_rounded), suffixIcon: Icon(Icons.keyboard_arrow_down_rounded)),
                child: Text(formatDate(date), style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 17),
            _FieldLabel('Catatan (Opsional)'),
            TextField(controller: noteController, maxLines: 2, decoration: const InputDecoration(hintText: 'Tambahkan keterangan transaksi...')),
            const SizedBox(height: 26),
            PrimaryButton(label: saving ? 'Menyimpan...' : 'Simpan Transaksi', onPressed: saving ? null : _save),
            const SizedBox(height: 10),
            Center(child: Text('Data tersimpan di perangkat ini.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11))),
          ],
        ),
      ),
    );
  }

  void _changeType(String value) {
    setState(() {
      type = value;
      categoryId = widget.controller.categories.where((c) => c['type'] == value).isNotEmpty
          ? widget.controller.categories.firstWhere((c) => c['type'] == value)['id'] as String
          : null;
    });
  }
}

class _TypeChoice extends StatelessWidget {
  const _TypeChoice({required this.label, required this.selected, required this.color, required this.onTap});
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Expanded(child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: selected ? color.withValues(alpha: .15) : Colors.transparent, borderRadius: BorderRadius.circular(13)),
        child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: selected ? color : Theme.of(context).colorScheme.onSurfaceVariant)),
      ),
    ));
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.value);
  final String value;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)));
}

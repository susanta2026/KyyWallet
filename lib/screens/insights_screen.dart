import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../app_controller.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../widgets/app_widgets.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final income = controller.summary['income'] ?? 0;
    final expense = controller.summary['expense'] ?? 0;
    final categories = controller.expenseByCategory.where((e) => ((e['total'] as num?)?.toInt() ?? 0) > 0).toList();
    final maxCategory = categories.isEmpty ? 1 : (categories.first['total'] as num).toInt();

    final totalLimit = controller.totalBudgetLimit;
    final totalSpent = controller.totalBudgetSpent;
    final remainingDays = controller.budgetPeriodRemainingDays;
    final totalRemaining = totalLimit - totalSpent;
    final dailySafe = (remainingDays > 0 && totalRemaining > 0) ? (totalRemaining ~/ remainingDays) : 0;

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 26), sliver: SliverList(delegate: SliverChildListDelegate([
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Analisis & Anggaran', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('Periode aktif: ${controller.budgetPeriodLabel}',
                  style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ])),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: () => _exportPdf(context),
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
              label: const Text('Simpan PDF'),
            ),
          ]),
          const SizedBox(height: 14),
          SoftCard(
            onTap: () => _showPeriodDialog(context),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const IconBubble(icon: Icons.date_range_rounded, color: AppColors.gold, size: 42),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('Periode Anggaran', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: .16), borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        remainingDays > 0 ? 'Sisa $remainingDays hari' : 'Berakhir',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.gold),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Text(controller.budgetPeriodLabel, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text('Berikutnya otomatis: ${controller.nextBudgetPeriodLabel}',
                      style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ])),
                const Icon(Icons.edit_calendar_rounded, color: AppColors.gold),
              ]),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Atur tanggal / tujuan tabungan',
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                TextButton.icon(
                  onPressed: () => _confirmClosePeriodNow(context),
                  icon: const Icon(Icons.task_alt_rounded, size: 16),
                  label: const Text('Evaluasi & Tutup Periode', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _InsightMetric(title: 'Pemasukan', value: income, color: AppColors.income, icon: Icons.south_west_rounded)),
            const SizedBox(width: 10),
            Expanded(child: _InsightMetric(title: 'Pengeluaran', value: expense, color: AppColors.expense, icon: Icons.north_east_rounded)),
          ]),
          const SizedBox(height: 12),
          SoftCard(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Arus Kas Bersih • ${controller.budgetPeriodLabel}', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 7),
              Text(rupiah(income - expense), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: income - expense >= 0 ? AppColors.income : AppColors.expense)),
            ])),
            const Icon(Icons.auto_graph_rounded, color: AppColors.gold, size: 38),
          ])),
          const SizedBox(height: 23),
          SectionHeader('Anggaran Periode Ini', trailing: 'Tambah', onTrailing: () => _showBudgetForm(context)),
          if (controller.budgets.isNotEmpty) ...[
            SoftCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Total Batas Anggaran', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                Text(rupiah(totalLimit), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: totalLimit <= 0 ? 0.0 : (totalSpent / totalLimit).clamp(0.0, 1.0).toDouble(),
                  minHeight: 9,
                  color: totalSpent > totalLimit ? AppColors.expense : AppColors.gold,
                  backgroundColor: AppColors.gold.withValues(alpha: .15),
                ),
              ),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Terpakai: ${rupiah(totalSpent)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                Text(
                  totalRemaining >= 0
                      ? 'Sisa (calon tabungan): ${rupiah(totalRemaining)}'
                      : 'Minus: ${rupiah(totalSpent - totalLimit)}',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: totalRemaining >= 0 ? AppColors.income : AppColors.expense),
                ),
              ]),
              if (remainingDays > 0 && totalRemaining > 0) ...[
                const SizedBox(height: 6),
                Text('Batas aman belanja harian: ${rupiah(dailySafe)} / hari',
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ])),
            const SizedBox(height: 10),
          ],
          if (controller.budgets.isEmpty)
            SoftCard(child: Column(children: [
              const Icon(Icons.pie_chart_outline_rounded, color: AppColors.gold, size: 34),
              const SizedBox(height: 8),
              const Text('Belum ada anggaran pada periode ini', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Atur batas pengeluaran per kategori. Jika surplus akan otomatis masuk tabungan, jika minus akan dicatat sebagai evaluasi.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: () => _showBudgetForm(context), icon: const Icon(Icons.add), label: const Text('Buat Anggaran')),
            ]))
          else
            ...controller.budgets.map((budget) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BudgetCard(
                budget: budget,
                remainingDays: remainingDays,
                onEdit: () => _showBudgetForm(
                  context,
                  initialCategoryId: budget['category_id'] as String?,
                  initialAmount: (budget['amount'] as num?)?.toInt(),
                ),
                onDelete: () async {
                  await controller.db.deleteBudget(budget['id'] as String);
                  await controller.refresh();
                },
              ),
            )),
          if (controller.periodEvaluations.isNotEmpty) ...[
            const SizedBox(height: 22),
            const SectionHeader('Evaluasi & Sisa Tabungan Periode'),
            ...controller.periodEvaluations.map((evalItem) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _EvaluationCard(
                item: evalItem,
                onDelete: () async {
                  await controller.db.deletePeriodEvaluation(evalItem['id'] as String);
                  await controller.refresh();
                },
              ),
            )),
          ],
          const SizedBox(height: 22),
          SectionHeader('Pengeluaran per Kategori'),
          if (categories.isEmpty)
            const SoftCard(child: Padding(padding: EdgeInsets.all(12), child: Text('Belum ada pengeluaran pada periode ini.', textAlign: TextAlign.center)))
          else
            SoftCard(child: Column(children: [
              for (var i = 0; i < categories.length; i++) ...[
                _CategorySpendRow(item: categories[i], max: maxCategory),
                if (i != categories.length - 1) const SizedBox(height: 15),
              ],
            ])),
          const SizedBox(height: 21),
          SectionHeader('Target Tabungan', trailing: 'Tambah', onTrailing: () => _showGoalForm(context)),
          if (controller.goals.isEmpty)
            SoftCard(child: Column(children: [
              const Icon(Icons.savings_outlined, color: AppColors.gold, size: 34),
              const SizedBox(height: 8),
              const Text('Belum ada target tabungan', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Sisa anggaran tiap akhir periode juga dapat otomatis dialokasikan ke sini.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: () => _showGoalForm(context), icon: const Icon(Icons.add), label: const Text('Buat Target')),
            ]))
          else
            ...controller.goals.map((goal) => Padding(padding: const EdgeInsets.only(bottom: 10), child: _GoalCard(
              goal: goal,
              onAdd: () => _showGoalContribution(context, goal),
              onDelete: () async { await controller.db.deleteGoal(goal['id'] as String); await controller.refresh(); },
            ))),
          const SizedBox(height: 15),
          Text('Catatan: target tabungan adalah alokasi virtual dan tidak mengubah saldo wallet. Transfer ke rekening tabungan dicatat melalui menu Transfer.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10.5, height: 1.4)),
        ]))),
      ]),
    );
  }

  Future<void> _confirmClosePeriodNow(BuildContext context) async {
    final totalLimit = controller.totalBudgetLimit;
    final totalSpent = controller.totalBudgetSpent;
    final diff = totalLimit - totalSpent;

    String preview;
    if (controller.budgets.isEmpty) {
      preview = 'Belum ada anggaran di periode ini. Periode akan langsung digeser ke ${controller.nextBudgetPeriodLabel}.';
    } else if (diff > 0) {
      preview = 'Sisa anggaran sebesar ${rupiah(diff)} akan otomatis ditambahkan ke Target Tabungan, lalu periode bergeser ke ${controller.nextBudgetPeriodLabel}.';
    } else if (diff == 0) {
      preview = 'Pengeluaran pas sesuai batas ${rupiah(totalLimit)}. Catatan evaluasi akan disimpan dan periode bergeser ke ${controller.nextBudgetPeriodLabel}.';
    } else {
      preview = 'Anggaran minus ${rupiah(-diff)} akan dicatat sebagai bahan evaluasi, lalu periode bergeser ke ${controller.nextBudgetPeriodLabel}.';
    }

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tutup & Evaluasi Periode?', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Text(preview),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Proses Sekarang')),
        ],
      ),
    );

    if (accepted == true) {
      final summaryMsg = await controller.closeCurrentPeriodNow();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(summaryMsg)));
      }
    }
  }

  Future<void> _showPeriodDialog(BuildContext context) async {
    DateTime start = controller.budgetPeriodStart;
    DateTime end = controller.budgetPeriodEnd;
    String selectedGoalId = controller.surplusGoalId ?? '';

    DateTime oneMonthFrom(DateTime s) {
      final base = DateTime(s.year, s.month + 1, 1);
      final maxDay = DateTime(base.year, base.month + 1, 0).day;
      return DateTime(base.year, base.month, s.day > maxDay ? maxDay : s.day);
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) {
          final next = AppController.advanceOnePeriod(start, end);
          return AlertDialog(
            title: const Text('Atur Periode & Tabungan', style: TextStyle(fontWeight: FontWeight.w900)),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Pilih tanggal mulai dan selesai. Saat periode selesai, anggaran otomatis pindah ke siklus berikutnya.',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: start,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setLocal(() {
                        start = DateTime(picked.year, picked.month, picked.day);
                        if (end.isBefore(start)) {
                          end = oneMonthFrom(start);
                        }
                      });
                    }
                  },
                  icon: const Icon(Icons.event_available_rounded),
                  label: Text('Mulai: ${AppController.formatShortDate(start)}'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: end.isBefore(start) ? start : end,
                      firstDate: start,
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setLocal(() {
                        end = DateTime(picked.year, picked.month, picked.day);
                      });
                    }
                  },
                  icon: const Icon(Icons.event_busy_rounded),
                  label: Text('Selesai: ${AppController.formatShortDate(end)}'),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  ActionChip(
                    label: const Text('+1 Bulan dari Mulai', style: TextStyle(fontSize: 11)),
                    onPressed: () => setLocal(() => end = oneMonthFrom(start)),
                  ),
                  ActionChip(
                    label: const Text('Bulan Kalender', style: TextStyle(fontSize: 11)),
                    onPressed: () => setLocal(() {
                      final now = DateTime.now();
                      start = DateTime(now.year, now.month, 1);
                      end = DateTime(now.year, now.month + 1, 0);
                    }),
                  ),
                ]),
                const SizedBox(height: 14),
                const Text('Jika Anggaran Lebih (Surplus), Masukkan ke:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: controller.goals.any((g) => g['id'] == selectedGoalId) ? selectedGoalId : '',
                  decoration: const InputDecoration(labelText: 'Target Tabungan Tujuan'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Otomatis (Tabungan Sisa Anggaran)')),
                    ...controller.goals.map(
                      (g) => DropdownMenuItem(value: g['id'] as String, child: Text(g['name'] as String)),
                    ),
                  ],
                  onChanged: (v) => setLocal(() => selectedGoalId = v ?? ''),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Durasi: ${end.difference(start).inDays + 1} hari', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text('Otomatis berikutnya: ${AppController.formatPeriodRange(next.start, next.end)}',
                        style: const TextStyle(fontSize: 11)),
                  ]),
                ),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
              FilledButton(
                onPressed: () async {
                  await controller.setSurplusGoalId(selectedGoalId.isEmpty ? null : selectedGoalId);
                  await controller.setBudgetPeriod(start, end);
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showBudgetForm(BuildContext context, {String? initialCategoryId, int? initialAmount}) async {
    var categories = List>.from(controller.expenseCategories);
    String categoryId = (initialCategoryId != null && categories.any((c) => c['id'] == initialCategoryId))
        ? initialCategoryId
        : (categories.isNotEmpty ? categories.first['id'] as String : '');
    final amount = TextEditingController(text: initialAmount != null ? '$initialAmount' : '');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(initialAmount != null ? 'Edit Anggaran' : 'Buat Anggaran', style: const TextStyle(fontWeight: FontWeight.w900)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Kategori Pengeluaran', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                TextButton.icon(
                  onPressed: () async {
                    final newCatId = await _showQuickAddCategoryDialog(context);
                    if (newCatId != null) {
                      categories = List>.from(controller.expenseCategories);
                      setLocal(() => categoryId = newCatId);
                    }
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                  label: const Text('Kategori Baru', style: TextStyle(fontSize: 12)),
                ),
              ]),
              if (categories.isNotEmpty)
                DropdownButtonFormField<String>(
                  value: categoryId,
                  decoration: const InputDecoration(labelText: 'Pilih Kategori'),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c['id'] as String, child: Text(c['name'] as String)))
                      .toList(),
                  onChanged: (v) => setLocal(() => categoryId = v ?? categoryId),
                ),
              const SizedBox(height: 13),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Batas Anggaran', prefixText: 'Rp '),
              ),
              const SizedBox(height: 10),
              Text('Periode aktif: ${controller.budgetPeriodLabel}',
                  style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                final value = int.tryParse(amount.text) ?? 0;
                if (categoryId.isEmpty || value <= 0) return;
                await controller.db.addBudget(
                  categoryId: categoryId,
                  amount: value,
                  month: controller.budgetPeriodKey,
                );
                await controller.refresh();
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
  }

  Future<String?> _showQuickAddCategoryDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    String selectedIcon = 'category';
    const iconOptions = <MapEntry<String, String>>[
      MapEntry('category', 'Umum'),
      MapEntry('restaurant', 'Makan'),
      MapEntry('directions_car', 'Transport'),
      MapEntry('shopping_bag', 'Belanja'),
      MapEntry('receipt_long', 'Tagihan'),
      MapEntry('movie', 'Hiburan'),
      MapEntry('medical_services', 'Kesehatan'),
      MapEntry('school', 'Edukasi'),
      MapEntry('home', 'Rumah'),
      MapEntry('payments', 'Keuangan'),
    ];

    String? createdId;
    await showDialog<void>(
      context: context,
      builder: (catDialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Tambah Kategori Baru', style: TextStyle(fontWeight: FontWeight.w900)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nama Kategori', hintText: 'Contoh: Kopi, Cicilan, Skincare'),
              ),
              const SizedBox(height: 14),
              const Text('Pilih Ikon', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: iconOptions.map((entry) {
                  final active = selectedIcon == entry.key;
                  return ChoiceChip(
                    avatar: Icon(iconForKey(entry.key), size: 16),
                    label: Text(entry.value, style: const TextStyle(fontSize: 11)),
                    selected: active,
                    onSelected: (_) => setLocal(() => selectedIcon = entry.key),
                  );
                }).toList(),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(catDialogContext), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                createdId = await controller.db.addCategory(
                  name: nameCtrl.text.trim(),
                  type: 'expense',
                  icon: selectedIcon,
                );
                await controller.refresh();
                if (catDialogContext.mounted) Navigator.pop(catDialogContext);
              },
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    return createdId;
  }

  Future<void> _exportPdf(BuildContext context) async {
    try {
      final txns = await controller.db.getTransactionsInRange(
        start: controller.budgetPeriodStart,
        end: controller.budgetPeriodEnd,
      );
      final income = controller.summary['income'] ?? 0;
      final expense = controller.summary['expense'] ?? 0;
      final net = income - expense;
      final totalLimit = controller.totalBudgetLimit;
      final totalSpent = controller.totalBudgetSpent;
      final totalRemaining = totalLimit - totalSpent;

      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.all(28),
          build: (pwContext) => [
            pw.Container(
              padding: pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#14243A'),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    pw.Text('KyyWallet - Laporan Anggaran & Keuangan',
                        style: pw.TextStyle(color: PdfColors.white, fontSize: 15, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text('Pengguna: ${controller.userName}  |  Periode: ${controller.budgetPeriodLabel}',
                        style: pw.TextStyle(color: PdfColors.grey300, fontSize: 10)),
                  ]),
                  pw.Text('Dicetak: ${AppController.formatShortDate(DateTime.now())}',
                      style: pw.TextStyle(color: PdfColors.grey300, fontSize: 9)),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text('1. Ringkasan Keuangan Periode Ini',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              children: [
                _pdfRow(['Total Pemasukan', 'Total Pengeluaran', 'Arus Kas Bersih', 'Total Saldo Wallet'], header: true),
                _pdfRow([rupiah(income), rupiah(expense), rupiah(net), rupiah(controller.totalBalance)]),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Text('2. Anggaran per Kategori (${controller.budgetPeriodLabel})',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            if (controller.budgets.isEmpty)
              pw.Text('Belum ada batas anggaran yang diatur pada periode ini.', style: pw.TextStyle(fontSize: 10))
            else
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                children: [
                  _pdfRow(['Kategori', 'Batas Anggaran', 'Terpakai', 'Sisa / Minus', 'Status'], header: true),
                  ...controller.budgets.map((b) {
                    final limit = (b['amount'] as num).toInt();
                    final spent = (b['spent'] as num?)?.toInt() ?? 0;
                    final diff = limit - spent;
                    final pct = limit > 0 ? ((spent / limit) * 100).toStringAsFixed(0) : '0';
                    final status = diff < 0 ? 'Minus ($pct%)' : 'Aman ($pct%)';
                    return _pdfRow([
                      '${b['category_name'] ?? 'Kategori'}',
                      rupiah(limit),
                      rupiah(spent),
                      diff >= 0 ? rupiah(diff) : '-${rupiah(spent - limit)}',
                      status,
                    ]);
                  }),
                  _pdfRow([
                    'TOTAL ANGGARAN',
                    rupiah(totalLimit),
                    rupiah(totalSpent),
                    totalRemaining >= 0 ? rupiah(totalRemaining) : '-${rupiah(totalSpent - totalLimit)}',
                    totalRemaining >= 0 ? 'Surplus -> Tabungan' : 'Minus (Evaluasi)',
                  ], header: true),
                ],
              ),
            if (controller.periodEvaluations.isNotEmpty) ...[
              pw.SizedBox(height: 16),
              pw.Text('3. Riwayat Evaluasi & Sisa Tabungan Periode Sebelumnya',
                  style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 6),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                children: [
                  _pdfRow(['Periode', 'Batas', 'Terpakai', 'Hasil & Catatan Evaluasi'], header: true),
                  ...controller.periodEvaluations.map((ev) {
                    return _pdfRow([
                      '${ev['period_label'] ?? '-'}',
                      rupiah((ev['total_limit'] as num?)?.toInt() ?? 0),
                      rupiah((ev['total_spent'] as num?)?.toInt() ?? 0),
                      '${ev['evaluation_note'] ?? '-'}',
                    ]);
                  }),
                ],
              ),
            ],
            pw.SizedBox(height: 16),
            pw.Text('${controller.periodEvaluations.isNotEmpty ? '4' : '3'}. Rincian Transaksi Periode Ini (${txns.length} transaksi)',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            if (txns.isEmpty)
              pw.Text('Belum ada transaksi pada rentang tanggal periode ini.', style: pw.TextStyle(fontSize: 10))
            else
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                children: [
                  _pdfRow(['Tanggal', 'Jenis', 'Kategori / Keterangan', 'Wallet', 'Nominal'], header: true),
                  ...txns.map((t) {
                    final parsedDate = DateTime.tryParse(t['transaction_date'] as String? ?? '');
                    final dateLabel = parsedDate != null ? AppController.formatShortDate(parsedDate) : '-';
                    final type = t['type'] as String? ?? '';
                    final typeLabel = type == 'income' ? 'Masuk' : type == 'expense' ? 'Keluar' : 'Transfer';
                    final note = (t['note'] as String? ?? '').trim();
                    final title = type == 'transfer'
                        ? '${t['source_wallet_name'] ?? '-'} -> ${t['destination_wallet_name'] ?? '-'}'
                        : '${t['category_name'] ?? '-'}${note.isNotEmpty ? ' ($note)' : ''}';
                    final walletLabel = type == 'transfer' ? '-' : '${t['wallet_name'] ?? '-'}';
                    return _pdfRow([
                      dateLabel,
                      typeLabel,
                      title,
                      walletLabel,
                      rupiah((t['amount'] as num?)?.toInt() ?? 0),
                    ]);
                  }),
                ],
              ),
          ],
        ),
      );

      final Uint8List pdfBytes = await doc.save();
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Simpan Laporan Anggaran PDF',
        fileName: 'KyyWallet_Anggaran_${controller.budgetPeriodKey}.pdf',
        bytes: pdfBytes,
      );
      if (context.mounted && savedUri != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan PDF berhasil disimpan.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF: $e')),
        );
      }
    }
  }

  pw.TableRow _pdfRow(List<String> cells, {bool header = false}) {
    return pw.TableRow(
      decoration: header ? pw.BoxDecoration(color: PdfColors.grey200) : null,
      children: cells
          .map((text) => pw.Padding(
                padding: pw.EdgeInsets.all(6),
                child: pw.Text(
                  text,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
                  ),
                ),
              ))
          .toList(),
    );
  }

  Future<void> _showGoalForm(BuildContext context) async {
    final name = TextEditingController();
    final target = TextEditingController();
    final saved = TextEditingController(text: '0');
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Target Tabungan Baru', style: TextStyle(fontWeight: FontWeight.w900)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama Target', hintText: 'Contoh: Beli Laptop')),
        const SizedBox(height: 12),
        TextField(controller: target, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Target Nominal', prefixText: 'Rp ')),
        const SizedBox(height: 12),
        TextField(controller: saved, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Dana Terkumpul', prefixText: 'Rp ')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
        FilledButton(onPressed: () async {
          final targetValue = int.tryParse(target.text) ?? 0;
          final savedValue = int.tryParse(saved.text) ?? 0;
          if (name.text.trim().isEmpty || targetValue <= 0 || savedValue < 0) return;
          await controller.db.addGoal(name: name.text, target: targetValue, saved: savedValue);
          await controller.refresh();
          if (dialogContext.mounted) Navigator.pop(dialogContext);
        }, child: const Text('Simpan'))],
    ));
    name.dispose(); target.dispose(); saved.dispose();
  }

  Future<void> _showGoalContribution(BuildContext context, Map<String, Object?> goal) async {
    final saved = TextEditingController();
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text('Tambah Dana · ${goal['name']}'),
      content: TextField(controller: saved, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(labelText: 'Total dana terkumpul yang baru', prefixText: 'Rp ')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
        FilledButton(onPressed: () async {
          final value = int.tryParse(saved.text) ?? -1;
          if (value < 0) return;
          await controller.db.updateGoalProgress(goal['id'] as String, value);
          await controller.refresh();
          if (dialogContext.mounted) Navigator.pop(dialogContext);
        }, child: const Text('Perbarui'))],
    ));
    saved.dispose();
  }
}

class _InsightMetric extends StatelessWidget {
  const _InsightMetric({required this.title, required this.value, required this.color, required this.icon});
  final String title; final int value; final Color color; final IconData icon;
  @override
  Widget build(BuildContext context) => SoftCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(icon, color: color, size: 19), const SizedBox(height: 8),
    Text(title, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
    const SizedBox(height: 5), FittedBox(fit: BoxFit.scaleDown, child: Text(rupiah(value), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color))),
  ]));
}

class _CategorySpendRow extends StatelessWidget {
  const _CategorySpendRow({required this.item, required this.max});
  final Map<String, Object?> item; final int max;
  @override
  Widget build(BuildContext context) {
    final amount = (item['total'] as num?)?.toInt() ?? 0;
    final ratio = (amount / max).clamp(0.0, 1.0).toDouble();
    return Row(children: [
      IconBubble(icon: iconForKey(item['icon'] as String?), color: AppColors.expense, size: 36),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(item['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)), Text(rupiah(amount), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11))]),
        const SizedBox(height: 7), ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: ratio, minHeight: 6, color: AppColors.expense, backgroundColor: AppColors.expense.withValues(alpha: .12))),
      ])),
    ]);
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.remainingDays,
    required this.onEdit,
    required this.onDelete,
  });
  final Map<String, Object?> budget;
  final int remainingDays;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final limit = (budget['amount'] as num).toInt();
    final spent = (budget['spent'] as num?)?.toInt() ?? 0;
    final ratio = limit <= 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0).toDouble();
    final over = spent > limit;
    final remaining = limit - spent;
    final dailySafe = (remainingDays > 0 && remaining > 0) ? (remaining ~/ remainingDays) : 0;

    return SoftCard(
      onTap: onEdit,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconBubble(icon: iconForKey(budget['category_icon'] as String?), color: AppColors.gold, size: 38),
          const SizedBox(width: 10),
          Expanded(child: Text(budget['category_name'] as String? ?? 'Kategori', style: const TextStyle(fontWeight: FontWeight.w800))),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'edit') onEdit();
              if (v == 'delete') onDelete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit Batas Anggaran')),
              PopupMenuItem(value: 'delete', child: Text('Hapus Anggaran')),
            ],
          ),
        ]),
        const SizedBox(height: 13),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Terpakai ${rupiah(spent)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          Text('Dari ${rupiah(limit)}', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            color: over ? AppColors.expense : AppColors.gold,
            backgroundColor: AppColors.gold.withValues(alpha: .13),
          ),
        ),
        const SizedBox(height: 7),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(
            over ? 'Minus ${rupiah(spent - limit)}' : 'Sisa ${rupiah(remaining)}',
            style: TextStyle(fontSize: 11, color: over ? AppColors.expense : AppColors.income, fontWeight: FontWeight.w700),
          ),
          if (!over && remainingDays > 0)
            Text('~${rupiah(dailySafe)}/hari', style: TextStyle(fontSize: 10.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      ]),
    );
  }
}

class _EvaluationCard extends StatelessWidget {
  const _EvaluationCard({required this.item, required this.onDelete});
  final Map<String, Object?> item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final diff = (item['diff_amount'] as num?)?.toInt() ?? 0;
    final savedToGoal = (item['saved_to_goal'] as num?)?.toInt() ?? 0;
    final isSurplus = diff > 0;
    final isDeficit = diff < 0;
    final accent = isSurplus ? AppColors.income : (isDeficit ? AppColors.expense : AppColors.gold);

    return SoftCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconBubble(
            icon: isSurplus ? Icons.savings_rounded : (isDeficit ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded),
            color: accent,
            size: 38,
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item['period_label'] as String? ?? 'Periode', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 2),
            Text(
              isSurplus
                  ? 'Surplus +${rupiah(diff)} -> Tabungan'
                  : (isDeficit ? 'Minus -${rupiah(-diff)} (Perlu Evaluasi)' : 'Pas Sesuai Batas'),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent),
            ),
          ])),
          PopupMenuButton<String>(
            onSelected: (_) => onDelete(),
            itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Hapus Catatan'))],
          ),
        ]),
        const SizedBox(height: 10),
        Text(
          item['evaluation_note'] as String? ?? '',
          style: TextStyle(fontSize: 11.5, height: 1.4, color: Theme.of(context).colorScheme.onSurface),
        ),
        if (savedToGoal > 0) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: AppColors.income.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
            child: Text(
              '+${rupiah(savedToGoal)} masuk ke "${item['goal_name'] ?? 'Tabungan Sisa Anggaran'}"',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.income),
            ),
          ),
        ],
      ]),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal, required this.onAdd, required this.onDelete});
  final Map<String, Object?> goal; final VoidCallback onAdd; final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final target = (goal['target_amount'] as num).toInt();
    final saved = (goal['saved_amount'] as num).toInt();
    final ratio = (saved / target).clamp(0.0, 1.0).toDouble();
    return SoftCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const IconBubble(icon: Icons.savings_rounded, color: AppColors.gold, size: 39), const SizedBox(width: 10),
        Expanded(child: Text(goal['name'] as String, style: const TextStyle(fontWeight: FontWeight.w800))),
        PopupMenuButton<String>(onSelected: (_) => onDelete(), itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Hapus Target'))]),
      ]),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(rupiah(saved), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)), Text('Target ${rupiah(target)}', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant))]),
      const SizedBox(height: 8),
      ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: ratio, minHeight: 8, color: AppColors.income, backgroundColor: AppColors.income.withValues(alpha: .13))),
      const SizedBox(height: 8),
      Row(children: [Expanded(child: Text('${(ratio * 100).toStringAsFixed(0)}% tercapai', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))), TextButton(onPressed: onAdd, child: const Text('Perbarui Dana'))]),
    ]));
  }
}

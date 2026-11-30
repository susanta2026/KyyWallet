import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 26), sliver: SliverList(delegate: SliverChildListDelegate([
          const Text('Analisis Keuangan', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('Pantau arus kas dan rencana keuanganmu.', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 17),
          Row(children: [
            Expanded(child: _InsightMetric(title: 'Pemasukan', value: income, color: AppColors.income, icon: Icons.south_west_rounded)),
            const SizedBox(width: 10),
            Expanded(child: _InsightMetric(title: 'Pengeluaran', value: expense, color: AppColors.expense, icon: Icons.north_east_rounded)),
          ]),
          const SizedBox(height: 12),
          SoftCard(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Arus Kas Bersih • ${monthLabel()}', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 7),
              Text(rupiah(income - expense), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: income - expense >= 0 ? AppColors.income : AppColors.expense)),
            ]),
            Icon(Icons.auto_graph_rounded, color: AppColors.gold, size: 38),
          ])),
          const SizedBox(height: 22),
          SectionHeader('Pengeluaran per Kategori'),
          if (categories.isEmpty)
            const SoftCard(child: Padding(padding: EdgeInsets.all(12), child: Text('Belum ada pengeluaran pada bulan ini.', textAlign: TextAlign.center)))
          else
            SoftCard(child: Column(children: [
              for (var i = 0; i < categories.length; i++) ...[
                _CategorySpendRow(item: categories[i], max: maxCategory),
                if (i != categories.length - 1) const SizedBox(height: 15),
              ],
            ])),
          const SizedBox(height: 23),
          SectionHeader('Anggaran Bulanan', trailing: 'Tambah', onTrailing: () => _showBudgetForm(context)),
          if (controller.budgets.isEmpty)
            SoftCard(child: Column(children: [
              const Icon(Icons.pie_chart_outline_rounded, color: AppColors.gold, size: 34),
              const SizedBox(height: 8), const Text('Belum ada anggaran', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4), Text('Buat batas pengeluaran agar keuangan lebih terkontrol.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 12), FilledButton.icon(onPressed: () => _showBudgetForm(context), icon: const Icon(Icons.add), label: const Text('Buat Anggaran')),
            ]))
          else
            ...controller.budgets.map((budget) => Padding(padding: const EdgeInsets.only(bottom: 10), child: _BudgetCard(
              budget: budget,
              onDelete: () async { await controller.db.deleteBudget(budget['id'] as String); await controller.refresh(); },
            ))),
          const SizedBox(height: 21),
          SectionHeader('Target Tabungan', trailing: 'Tambah', onTrailing: () => _showGoalForm(context)),
          if (controller.goals.isEmpty)
            SoftCard(child: Column(children: [
              const Icon(Icons.savings_outlined, color: AppColors.gold, size: 34),
              const SizedBox(height: 8), const Text('Belum ada target tabungan', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4), Text('Buat tujuan seperti dana darurat atau beli laptop.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 12), FilledButton.icon(onPressed: () => _showGoalForm(context), icon: const Icon(Icons.add), label: const Text('Buat Target')),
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

  Future<void> _showBudgetForm(BuildContext context) async {
    final categories = controller.expenseCategories;
    if (categories.isEmpty) return;
    String categoryId = categories.first['id'] as String;
    final amount = TextEditingController();
    await showDialog<void>(context: context, builder: (dialogContext) => StatefulBuilder(builder: (context, setLocal) => AlertDialog(
      title: const Text('Buat Anggaran', style: TextStyle(fontWeight: FontWeight.w900)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(value: categoryId, decoration: const InputDecoration(labelText: 'Kategori'),
          items: categories.map((c) => DropdownMenuItem(value: c['id'] as String, child: Text(c['name'] as String))).toList(),
          onChanged: (v) => setLocal(() => categoryId = v ?? categoryId)),
        const SizedBox(height: 13),
        TextField(controller: amount, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Batas Anggaran', prefixText: 'Rp ')),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: Text('Periode: ${monthLabel()}', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant))),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
        FilledButton(onPressed: () async {
          final value = int.tryParse(amount.text) ?? 0;
          if (value <= 0) return;
          await controller.db.addBudget(categoryId: categoryId, amount: value, month: monthKey());
          await controller.refresh();
          if (dialogContext.mounted) Navigator.pop(dialogContext);
        }, child: const Text('Simpan'))],
    )));
    amount.dispose();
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
  const _BudgetCard({required this.budget, required this.onDelete});
  final Map<String, Object?> budget; final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final limit = (budget['amount'] as num).toInt();
    final spent = (budget['spent'] as num?)?.toInt() ?? 0;
    final ratio = (spent / limit).clamp(0.0, 1.0).toDouble();
    final over = spent > limit;
    return SoftCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [IconBubble(icon: iconForKey(budget['category_icon'] as String?), color: AppColors.gold, size: 38), const SizedBox(width: 10),
        Expanded(child: Text(budget['category_name'] as String? ?? 'Kategori', style: const TextStyle(fontWeight: FontWeight.w800))),
        PopupMenuButton<String>(onSelected: (_) => onDelete(), itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Hapus Anggaran'))]),
      ]),
      const SizedBox(height: 13),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Terpakai ${rupiah(spent)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)), Text('Dari ${rupiah(limit)}', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant))]),
      const SizedBox(height: 8),
      ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: ratio, minHeight: 8, color: over ? AppColors.expense : AppColors.gold, backgroundColor: AppColors.gold.withValues(alpha: .13))),
      const SizedBox(height: 7),
      Text(over ? 'Melebihi anggaran ${rupiah(spent - limit)}' : 'Sisa ${rupiah(limit - spent)}', style: TextStyle(fontSize: 11, color: over ? AppColors.expense : AppColors.income, fontWeight: FontWeight.w700)),
    ]));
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

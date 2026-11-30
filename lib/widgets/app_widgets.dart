import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.onTrailing});
  final String title;
  final String? trailing;
  final VoidCallback? onTrailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
        if (trailing != null)
          TextButton(
            onPressed: onTrailing,
            child: Text(trailing!, style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }
}

class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? const Color(0xFF192534) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class IconBubble extends StatelessWidget {
  const IconBubble({super.key, required this.icon, this.color = AppColors.gold, this.size = 44});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(15)),
      child: Icon(icon, color: color, size: size * .52),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.description, this.buttonText, this.onPressed});
  final IconData icon;
  final String title;
  final String description;
  final String? buttonText;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: .13), shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.gold, size: 40),
            ),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            const SizedBox(height: 8),
            Text(description, textAlign: TextAlign.center, style: TextStyle(color: color, height: 1.45)),
            if (buttonText != null) ...[
              const SizedBox(height: 18),
              FilledButton.icon(onPressed: onPressed, icon: const Icon(Icons.add), label: Text(buttonText!)),
            ],
          ],
        ),
      ),
    );
  }
}

IconData iconForKey(String? key) {
  switch (key) {
    case 'wallet': return Icons.account_balance_wallet_rounded;
    case 'smartphone': return Icons.smartphone_rounded;
    case 'account_balance': return Icons.account_balance_rounded;
    case 'work': return Icons.work_rounded;
    case 'store': return Icons.storefront_rounded;
    case 'redeem': return Icons.card_giftcard_rounded;
    case 'card_giftcard': return Icons.card_giftcard_rounded;
    case 'payments': return Icons.payments_rounded;
    case 'restaurant': return Icons.restaurant_rounded;
    case 'directions_car': return Icons.directions_car_rounded;
    case 'shopping_bag': return Icons.shopping_bag_rounded;
    case 'receipt_long': return Icons.receipt_long_rounded;
    case 'movie': return Icons.movie_rounded;
    case 'medical_services': return Icons.medical_services_rounded;
    case 'school': return Icons.school_rounded;
    case 'home': return Icons.home_rounded;
    default: return Icons.category_rounded;
  }
}

Color transactionColor(String type) {
  if (type == 'income') return AppColors.income;
  if (type == 'expense') return AppColors.expense;
  return AppColors.transfer;
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.transaction, required this.onTap, this.showDate = true});
  final Map<String, Object?> transaction;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final type = transaction['type'] as String? ?? 'expense';
    final color = transactionColor(type);
    final icon = type == 'transfer'
        ? Icons.swap_horiz_rounded
        : iconForKey(transaction['category_icon'] as String?);
    final date = DateTime.tryParse(transaction['transaction_date'] as String? ?? '') ?? DateTime.now();
    final amount = (transaction['amount'] as num?)?.toInt() ?? 0;
    final title = type == 'transfer'
        ? 'Transfer Wallet'
        : (transaction['category_name'] as String? ?? 'Transaksi');
    final subtitle = type == 'transfer'
        ? '${transaction['source_wallet_name'] ?? '-'} → ${transaction['destination_wallet_name'] ?? '-'}'
        : (transaction['wallet_name'] as String? ?? 'Wallet');
    final sign = type == 'income' ? '+' : (type == 'expense' ? '−' : '');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            IconBubble(icon: icon, color: color, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  const SizedBox(height: 4),
                  Text('$subtitle${showDate ? ' · ${formatDate(date)}' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text('$sign${rupiah(amount)}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: color)),
          ],
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.navyDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        icon: Icon(icon ?? Icons.check_rounded),
        label: Text(label),
      ),
    );
  }
}

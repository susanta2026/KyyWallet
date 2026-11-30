import 'package:intl/intl.dart';

final NumberFormat rupiahFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

String rupiah(num amount) => rupiahFormat.format(amount);
String shortRupiah(num amount) {
  final value = amount.abs();
  if (value >= 1000000000) return 'Rp ${(value / 1000000000).toStringAsFixed(1)} M';
  if (value >= 1000000) return 'Rp ${(value / 1000000).toStringAsFixed(1)} jt';
  if (value >= 1000) return 'Rp ${(value / 1000).toStringAsFixed(0)} rb';
  return rupiah(amount);
}

String formatDate(DateTime date) => DateFormat('dd MMM yyyy', 'id_ID').format(date);
String monthLabel([DateTime? date]) => DateFormat('MMMM yyyy', 'id_ID').format(date ?? DateTime.now());
String monthKey([DateTime? date]) {
  final d = date ?? DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}';
}

String amountWithSign(String type, int amount) {
  final sign = type == 'income' ? '+' : (type == 'expense' ? '−' : '');
  return '$sign${rupiah(amount)}';
}

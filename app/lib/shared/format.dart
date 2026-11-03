import 'package:intl/intl.dart';

/// 1500000 -> "1,500,000 ₫" (theo locale hiện tại của intl).
String formatVnd(int amount) => '${NumberFormat.decimalPattern().format(amount)} ₫';

String formatRange(int min, int max) => min == max ? formatVnd(max) : '${formatVnd(min)} – ${formatVnd(max)}';

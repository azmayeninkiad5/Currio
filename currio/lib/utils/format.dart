// Small formatting helpers. In a real app you might use the `intl` package;
// writing them by hand keeps this project dependency-free and shows how
// they work.

const kMonthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const kWeekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// 12150 → "12,150.00" (with [decimals] = 2).
String formatNumber(double value, {int decimals = 2}) {
  final fixed = value.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final whole = parts[0];

  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    // Put a comma before every group of three digits, counted from the right.
    if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
    buffer.write(whole[i]);
  }

  final sign = value < 0 ? '-' : '';
  final fraction = parts.length > 1 ? '.${parts[1]}' : '';
  return '$sign$buffer$fraction';
}

/// Drops ".00" for whole numbers: 6075 → "6,075", 6075.5 → "6,075.50".
String formatCompact(double value) {
  final isWhole = (value - value.roundToDouble()).abs() < 0.005;
  return formatNumber(value, decimals: isWhole ? 0 : 2);
}

/// Exchange rates: 121.5 → "121.50", 0.00823 → "0.00823",
/// 0.0082 → "0.0082" (small rates keep up to 6 decimals, no trailing
/// zeros, so 1 BDT = 0.008008 USD still shows its precision).
String formatRate(double rate) {
  if (rate >= 1) return formatNumber(rate);
  final fixed = rate.toStringAsFixed(rate >= 0.01 ? 4 : 6);
  return fixed.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

/// 0.4 → "+0.4%", -0.3 → "-0.3%".
String formatPercent(double percent) {
  final sign = percent >= 0 ? '+' : '-';
  return '$sign${percent.abs().toStringAsFixed(1)}%';
}

/// 14:05 → "2:05 PM".
String formatTime(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Today", "Yesterday" or a short date like "12 Oct".
String dayLabel(DateTime day, DateTime now) {
  if (isSameDay(day, now)) return 'Today';
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  if (isSameDay(day, yesterday)) return 'Yesterday';
  return '${day.day} ${kMonthShort[day.month - 1]}';
}

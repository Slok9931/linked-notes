const List<String> _months = <String>[
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

/// Compact, locale-free date for list rows: "Today", "Yesterday", "Mar 4"
/// or "Mar 4, 2024" for other years. Both arguments should be in the same
/// time zone (normally local time).
String formatShortDate(DateTime date, DateTime now) {
  final d = DateTime(date.year, date.month, date.day);
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(d).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  final base = '${_months[date.month - 1]} ${date.day}';
  return date.year == now.year ? base : '$base, ${date.year}';
}

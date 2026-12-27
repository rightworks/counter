/// Friendly "how long since" wording.
library;

String timeSince(DateTime? then, {DateTime? now}) {
  if (then == null) return 'Never';
  final diff = (now ?? DateTime.now()).difference(then);
  // Also covers a clock that has been set back.
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) {
    final minutes = diff.inMinutes % 60;
    return minutes == 0
        ? '${diff.inHours} h ago'
        : '${diff.inHours} h $minutes min ago';
  }
  final days = diff.inDays;
  if (days < 14) return _plural(days, 'day');
  if (days < 60) return _plural(days ~/ 7, 'week');
  if (days < 730) return _plural(days ~/ 30, 'month');
  return _plural(days ~/ 365, 'year');
}

String _plural(int n, String unit) => '$n $unit${n == 1 ? '' : 's'} ago';

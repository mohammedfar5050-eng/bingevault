import 'package:intl/intl.dart';

class Fmt {
  Fmt._();

  static String minutes(int m) {
    if (m < 60) return '$m min';
    final h = m ~/ 60;
    final r = m % 60;
    return r == 0 ? '${h}h' : '${h}h ${r}m';
  }

  static String hours(double h) => h >= 10 ? '${h.round()} h' : '${h.toStringAsFixed(1)} h';

  static String date(DateTime d) => DateFormat('EEE d MMM').format(d);
  static String longDate(DateTime d) => DateFormat('EEEE d MMMM y').format(d);

  static String relativeDay(DateTime d, {DateTime? now}) {
    final today = DateTime((now ?? DateTime.now()).year, (now ?? DateTime.now()).month, (now ?? DateTime.now()).day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == -1) return 'Yesterday';
    if (diff == 1) return 'Tomorrow';
    if (diff > 1 && diff < 7) return 'In $diff days';
    return date(d);
  }

  static String timeAgo(DateTime? t) {
    if (t == null) return 'never';
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 45) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    return DateFormat('d MMM, HH:mm').format(t);
  }
}

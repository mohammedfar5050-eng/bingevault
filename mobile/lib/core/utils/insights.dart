import '../../data/models/vault_title.dart';
import '../../data/models/watch_session.dart';

/// Pure functions that turn raw records into dashboard numbers. Kept free of
/// Flutter so they are easy to unit-test.
class Insights {
  Insights._();

  static DateTime _d(DateTime x) => DateTime(x.year, x.month, x.day);

  /// Minutes watched on each of the last 7 days (oldest first, today last).
  static List<int> lastSevenDays(List<WatchSession> sessions, {DateTime? today}) {
    final end = _d(today ?? DateTime.now());
    final totals = List<int>.filled(7, 0);
    for (final s in sessions) {
      final diff = end.difference(_d(s.watchedOn)).inDays;
      if (diff >= 0 && diff < 7) totals[6 - diff] += s.minutes;
    }
    return totals;
  }

  /// Consecutive days (ending today or yesterday) with at least one session.
  static int streak(List<WatchSession> sessions, {DateTime? today}) {
    final days = sessions.map((s) => _d(s.watchedOn)).toSet();
    var cursor = _d(today ?? DateTime.now());
    if (!days.contains(cursor)) cursor = cursor.subtract(const Duration(days: 1));
    var count = 0;
    while (days.contains(cursor)) {
      count++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return count;
  }

  static int totalMinutes(List<WatchSession> sessions) => sessions.fold(0, (a, s) => a + s.minutes);

  /// Most frequent mood over the given sessions, or null.
  static Mood? topMood(List<WatchSession> sessions) {
    final counts = <Mood, int>{};
    for (final s in sessions) {
      if (s.mood != null) counts.update(s.mood!, (c) => c + 1, ifAbsent: () => 1);
    }
    if (counts.isEmpty) return null;
    return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  static Map<WatchStatus, int> statusCounts(List<VaultTitle> titles) => {
        for (final s in WatchStatus.values) s: titles.where((t) => t.status == s).length,
      };

  /// Hours still needed to finish everything being watched or planned.
  static double backlogHours(List<VaultTitle> titles) =>
      titles
          .where((t) => t.status == WatchStatus.watching || t.status == WatchStatus.planned)
          .fold<int>(0, (a, t) => a + t.remainingMinutes) /
      60;
}

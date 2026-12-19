/// Projects when a title will be finished under a binge plan – BingeVault's
/// signature feature ("At 90 min on weekends you finish Shōgun on 14 Feb").
class BingeProjection {
  const BingeProjection({
    required this.finishDate,
    required this.sessionsNeeded,
    required this.episodesPerSession,
    required this.remainingMinutes,
    required this.scheduledDays,
  });

  /// Null when nothing is left to watch.
  final DateTime? finishDate;
  final int sessionsNeeded;
  final int episodesPerSession;
  final int remainingMinutes;

  /// Every binge day from the start until the finish date (capped at 60).
  final List<DateTime> scheduledDays;

  bool get isDone => remainingMinutes <= 0;
}

class BingeCalculator {
  BingeCalculator._();

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// [daysMask]: bit 0 = Monday … bit 6 = Sunday.
  static BingeProjection project({
    required int remainingEpisodes,
    required int episodeRuntime,
    required int minutesPerDay,
    required int daysMask,
    required DateTime startDate,
    DateTime? today,
  }) {
    final remainingMinutes = remainingEpisodes * episodeRuntime;
    if (remainingEpisodes <= 0 || daysMask == 0 || minutesPerDay <= 0) {
      return BingeProjection(
        finishDate: null,
        sessionsNeeded: 0,
        episodesPerSession: 0,
        remainingMinutes: remainingMinutes < 0 ? 0 : remainingMinutes,
        scheduledDays: const [],
      );
    }

    // Whole episodes fit into a session; a long film/episode is split over days.
    final episodesPerSession = minutesPerDay ~/ episodeRuntime;
    final sessionsNeeded = episodesPerSession >= 1
        ? (remainingEpisodes / episodesPerSession).ceil()
        : (remainingMinutes / minutesPerDay).ceil();

    final now = _dateOnly(today ?? DateTime.now());
    var day = _dateOnly(startDate).isBefore(now) ? now : _dateOnly(startDate);
    final days = <DateTime>[];
    var found = 0;
    while (found < sessionsNeeded) {
      if (daysMask & (1 << (day.weekday - 1)) != 0) {
        found++;
        if (days.length < 60) days.add(day);
        if (found == sessionsNeeded) break;
      }
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return BingeProjection(
      finishDate: day,
      sessionsNeeded: sessionsNeeded,
      episodesPerSession: episodesPerSession,
      remainingMinutes: remainingMinutes,
      scheduledDays: days,
    );
  }
}

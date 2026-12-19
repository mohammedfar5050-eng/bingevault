import 'sync_state.dart';

/// A recurring viewing schedule for one title, e.g. "90 minutes on Sat & Sun".
class BingePlan {
  const BingePlan({
    required this.id,
    required this.titleId,
    required this.startDate,
    required this.minutesPerDay,
    required this.daysMask,
    this.active = true,
    this.version = 0,
    this.syncState = SyncState.pendingCreate,
  });

  final String id;
  final String titleId;
  final DateTime startDate;
  final int minutesPerDay;

  /// Bit 0 = Monday … bit 6 = Sunday.
  final int daysMask;
  final bool active;
  final int version;
  final SyncState syncState;

  static const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const dayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  bool includesWeekday(int weekday) => daysMask & (1 << (weekday - 1)) != 0;
  int get daysPerWeek => List.generate(7, (i) => (daysMask >> i) & 1).fold(0, (a, b) => a + b);

  String get daysLabel {
    if (daysMask == 0x7F) return 'Every day';
    if (daysMask == 0x60) return 'Weekends';
    if (daysMask == 0x1F) return 'Weekdays';
    return [for (var i = 0; i < 7; i++) if ((daysMask >> i) & 1 == 1) dayShort[i]].join(', ');
  }

  factory BingePlan.fromMap(Map<String, dynamic> m) => BingePlan(
        id: m['id'] as String,
        titleId: m['title_id'] as String,
        startDate: DateTime.parse(m['start_date'] as String),
        minutesPerDay: m['minutes_per_day'] as int,
        daysMask: m['days_mask'] as int,
        active: (m['active'] as bool?) ?? true,
        version: (m['version'] as int?) ?? 0,
        syncState: SyncState.parse(m[LocalKeys.sync]),
      );

  Map<String, dynamic> toMap() {
    final d = startDate;
    return {
      'id': id,
      'title_id': titleId,
      'start_date':
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      'minutes_per_day': minutesPerDay,
      'days_mask': daysMask,
      'active': active,
      'version': version,
    };
  }
}

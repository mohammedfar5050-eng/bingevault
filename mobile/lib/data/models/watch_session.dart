import 'sync_state.dart';

enum Mood {
  hyped('Hyped', '🔥'),
  cozy('Cozy', '☕'),
  emotional('Emotional', '😭'),
  mindBlown('Mind-blown', '🤯'),
  meh('Meh', '😐');

  const Mood(this.label, this.emoji);
  final String label;
  final String emoji;

  /// API value (`mind-blown` uses a hyphen on the server).
  String get apiValue => this == Mood.mindBlown ? 'mind-blown' : name;

  static Mood? parse(Object? v) {
    for (final m in Mood.values) {
      if (m.apiValue == v) return m;
    }
    return null;
  }
}

/// One entry in the watch log ("I watched 2 episodes of X tonight").
class WatchSession {
  const WatchSession({
    required this.id,
    required this.titleId,
    required this.watchedOn,
    required this.minutes,
    this.episodes = 0,
    this.mood,
    this.note,
    this.version = 0,
    this.syncState = SyncState.pendingCreate,
  });

  final String id;
  final String titleId;
  final DateTime watchedOn; // date only
  final int episodes;
  final int minutes;
  final Mood? mood;
  final String? note;
  final int version;
  final SyncState syncState;

  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  factory WatchSession.fromMap(Map<String, dynamic> m) => WatchSession(
        id: m['id'] as String,
        titleId: m['title_id'] as String,
        watchedOn: DateTime.parse(m['watched_on'] as String),
        episodes: (m['episodes'] as int?) ?? 0,
        minutes: m['minutes'] as int,
        mood: Mood.parse(m['mood']),
        note: m['note'] as String?,
        version: (m['version'] as int?) ?? 0,
        syncState: SyncState.parse(m[LocalKeys.sync]),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title_id': titleId,
        'watched_on': formatDate(watchedOn),
        'episodes': episodes,
        'minutes': minutes,
        'mood': mood?.apiValue,
        'note': note,
        'version': version,
      };
}

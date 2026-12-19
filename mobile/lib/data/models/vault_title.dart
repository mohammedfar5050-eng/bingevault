import 'sync_state.dart';

enum TitleKind {
  series('Series'),
  movie('Movie');

  const TitleKind(this.label);
  final String label;

  static TitleKind parse(Object? v) => TitleKind.values.firstWhere((k) => k.name == v, orElse: () => TitleKind.series);
}

enum WatchStatus {
  planned('Planned'),
  watching('Watching'),
  completed('Completed'),
  dropped('Dropped');

  const WatchStatus(this.label);
  final String label;

  static WatchStatus parse(Object? v) =>
      WatchStatus.values.firstWhere((s) => s.name == v, orElse: () => WatchStatus.planned);
}

/// A series or film in the user's vault.
class VaultTitle {
  const VaultTitle({
    required this.id,
    required this.name,
    required this.kind,
    required this.status,
    required this.totalEpisodes,
    required this.watchedEpisodes,
    required this.episodeRuntime,
    this.tvmazeId,
    this.rating,
    this.platform,
    this.genres,
    this.posterUrl,
    this.notes,
    this.version = 0,
    this.createdAt,
    this.updatedAt,
    this.syncState = SyncState.pendingCreate,
    this.syncError,
  });

  final String id;
  final int? tvmazeId;
  final String name;
  final TitleKind kind;
  final WatchStatus status;
  final int totalEpisodes;
  final int watchedEpisodes;
  final int episodeRuntime; // minutes per episode (or film length)
  final int? rating; // 1-5
  final String? platform;
  final String? genres;
  final String? posterUrl;
  final String? notes;

  // Sync metadata
  final int version;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final SyncState syncState;
  final String? syncError;

  double get progress => totalEpisodes == 0 ? 0 : watchedEpisodes / totalEpisodes;
  int get remainingEpisodes => (totalEpisodes - watchedEpisodes).clamp(0, totalEpisodes);
  int get remainingMinutes => remainingEpisodes * episodeRuntime;
  bool get isFinished => watchedEpisodes >= totalEpisodes;
  List<String> get genreList =>
      (genres ?? '').split(',').map((g) => g.trim()).where((g) => g.isNotEmpty).toList();

  factory VaultTitle.fromMap(Map<String, dynamic> m) => VaultTitle(
        id: m['id'] as String,
        tvmazeId: m['tvmaze_id'] as int?,
        name: m['name'] as String,
        kind: TitleKind.parse(m['kind']),
        status: WatchStatus.parse(m['status']),
        totalEpisodes: m['total_episodes'] as int,
        watchedEpisodes: (m['watched_episodes'] as int?) ?? 0,
        episodeRuntime: m['episode_runtime'] as int,
        rating: m['rating'] as int?,
        platform: m['platform'] as String?,
        genres: m['genres'] as String?,
        posterUrl: m['poster_url'] as String?,
        notes: m['notes'] as String?,
        version: (m['version'] as int?) ?? 0,
        createdAt: DateTime.tryParse(m['created_at'] as String? ?? ''),
        updatedAt: DateTime.tryParse(m['updated_at'] as String? ?? ''),
        syncState: SyncState.parse(m[LocalKeys.sync]),
        syncError: m[LocalKeys.syncError] as String?,
      );

  /// Business fields in the API's snake_case format.
  Map<String, dynamic> toMap() => {
        'id': id,
        'tvmaze_id': tvmazeId,
        'name': name,
        'kind': kind.name,
        'status': status.name,
        'total_episodes': totalEpisodes,
        'watched_episodes': watchedEpisodes,
        'episode_runtime': episodeRuntime,
        'rating': rating,
        'platform': platform,
        'genres': genres,
        'poster_url': posterUrl,
        'notes': notes,
        'version': version,
        'created_at': createdAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  VaultTitle copyWith({
    String? name,
    TitleKind? kind,
    WatchStatus? status,
    int? totalEpisodes,
    int? watchedEpisodes,
    int? episodeRuntime,
    int? Function()? rating,
    String? Function()? platform,
    String? Function()? genres,
    String? Function()? posterUrl,
    String? Function()? notes,
    int? Function()? tvmazeId,
  }) =>
      VaultTitle(
        id: id,
        tvmazeId: tvmazeId != null ? tvmazeId() : this.tvmazeId,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        status: status ?? this.status,
        totalEpisodes: totalEpisodes ?? this.totalEpisodes,
        watchedEpisodes: watchedEpisodes ?? this.watchedEpisodes,
        episodeRuntime: episodeRuntime ?? this.episodeRuntime,
        rating: rating != null ? rating() : this.rating,
        platform: platform != null ? platform() : this.platform,
        genres: genres != null ? genres() : this.genres,
        posterUrl: posterUrl != null ? posterUrl() : this.posterUrl,
        notes: notes != null ? notes() : this.notes,
        version: version,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncState: syncState,
        syncError: syncError,
      );

  /// Applies the progress rules shared by the form, quick "+1" and the watch log:
  /// the first watched episode moves a planned title to watching, and
  /// finishing the last episode marks it completed.
  VaultTitle withProgress(int watched) {
    final clamped = watched.clamp(0, totalEpisodes);
    var next = status;
    if (clamped >= totalEpisodes) {
      next = WatchStatus.completed;
    } else if (clamped > 0 && (status == WatchStatus.planned || status == WatchStatus.completed)) {
      next = WatchStatus.watching;
    } else if (clamped == 0 && status == WatchStatus.completed) {
      next = WatchStatus.planned;
    }
    return copyWith(watchedEpisodes: clamped, status: next);
  }
}

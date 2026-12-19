/// A show from the public TVmaze API used by the Discover screen.
class TvShow {
  const TvShow({
    required this.id,
    required this.name,
    this.genres = const [],
    this.premiered,
    this.network,
    this.imageUrl,
    this.rating,
    this.summary,
    this.runtime,
    this.status,
    this.episodeCount,
  });

  final int id;
  final String name;
  final List<String> genres;
  final String? premiered;
  final String? network;
  final String? imageUrl;
  final double? rating;
  final String? summary;
  final int? runtime;
  final String? status;
  final int? episodeCount;

  String? get year => (premiered != null && premiered!.length >= 4) ? premiered!.substring(0, 4) : null;

  static String? _stripHtml(String? html) =>
      html?.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&amp;', '&').replaceAll('&quot;', '"').trim();

  /// Parses the TVmaze `show` object (and optional `_embedded.episodes`).
  factory TvShow.fromTvmaze(Map<String, dynamic> j) {
    final image = j['image'] as Map<String, dynamic>?;
    final network = (j['network'] ?? j['webChannel']) as Map<String, dynamic>?;
    final embedded = j['_embedded'] as Map<String, dynamic>?;
    final episodes = embedded?['episodes'] as List?;
    return TvShow(
      id: j['id'] as int,
      name: j['name'] as String? ?? 'Untitled',
      genres: ((j['genres'] as List?) ?? const []).cast<String>(),
      premiered: j['premiered'] as String?,
      network: network?['name'] as String?,
      imageUrl: (image?['medium'] ?? image?['original']) as String?,
      rating: ((j['rating'] as Map?)?['average'] as num?)?.toDouble(),
      summary: _stripHtml(j['summary'] as String?),
      runtime: (j['averageRuntime'] ?? j['runtime']) as int?,
      status: j['status'] as String?,
      episodeCount: episodes?.length,
    );
  }

  /// Compact form stored in the offline cache.
  Map<String, dynamic> toCache() => {
        'id': id,
        'name': name,
        'genres': genres,
        'premiered': premiered,
        'network': network,
        'imageUrl': imageUrl,
        'rating': rating,
        'summary': summary,
        'runtime': runtime,
        'status': status,
        'episodeCount': episodeCount,
      };

  factory TvShow.fromCache(Map<String, dynamic> m) => TvShow(
        id: m['id'] as int,
        name: m['name'] as String,
        genres: ((m['genres'] as List?) ?? const []).cast<String>(),
        premiered: m['premiered'] as String?,
        network: m['network'] as String?,
        imageUrl: m['imageUrl'] as String?,
        rating: (m['rating'] as num?)?.toDouble(),
        summary: m['summary'] as String?,
        runtime: m['runtime'] as int?,
        status: m['status'] as String?,
        episodeCount: m['episodeCount'] as int?,
      );
}

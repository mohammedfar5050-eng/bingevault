import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/tv_show.dart';

/// Client for the public TVmaze REST API (no key required).
class TvmazeApi {
  TvmazeApi(this.client);

  final ApiClient client;

  /// GET /search/shows?q=
  Future<List<TvShow>> search(String query) async {
    final json = await client.get('/search/shows', query: {'q': query});
    if (json is! List) throw ApiException(ApiErrorType.invalidResponse, 'Unexpected search response');
    return json
        .whereType<Map>()
        .map((e) => e['show'])
        .whereType<Map>()
        .map((s) => TvShow.fromTvmaze(Map<String, dynamic>.from(s)))
        .toList();
  }

  /// GET /shows/:id?embed=episodes – details plus the episode count.
  Future<TvShow> show(int id) async {
    final json = await client.get('/shows/$id', query: {'embed': 'episodes'});
    if (json is! Map) throw ApiException(ApiErrorType.invalidResponse, 'Unexpected show response');
    return TvShow.fromTvmaze(Map<String, dynamic>.from(json));
  }
}

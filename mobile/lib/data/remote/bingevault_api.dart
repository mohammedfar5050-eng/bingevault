import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';

/// Typed access to every BingeVault REST endpoint.
/// Each method maps to exactly one HTTP request.
class BingeVaultApi {
  BingeVaultApi(this.client);

  final ApiClient client;

  set token(String? value) => client.token = value;

  // ------------------------------------------------------------------ auth
  Future<Map<String, dynamic>> register(String name, String email, String password) async =>
      _map(await client.post('/api/auth/register', {'name': name, 'email': email, 'password': password}));

  Future<Map<String, dynamic>> login(String email, String password) async =>
      _map(await client.post('/api/auth/login', {'email': email, 'password': password}));

  Future<Map<String, dynamic>> me() async => _map(_map(await client.get('/api/auth/me'))['user']);

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> changes) async =>
      _map(_map(await client.put('/api/auth/me', changes))['user']);

  Future<void> deleteAccount() => client.delete('/api/auth/me');

  Future<bool> health() async {
    final json = await client.get('/api/health', timeout: AppConfig.healthTimeout);
    return json is Map && json['status'] == 'ok';
  }

  // ------------------------------------------------- generic resource CRUD
  // entity is one of: titles, sessions, plans

  Future<List<Map<String, dynamic>>> list(String entity) async =>
      (_map(await client.get('/api/$entity'))['items'] as List).map(_map).toList();

  /// POST – create (the server treats a repeated id as an idempotent retry).
  Future<Map<String, dynamic>> create(String entity, Map<String, dynamic> body) async =>
      _map(await client.post('/api/$entity', body));

  /// PUT – update; [baseVersion] enables optimistic concurrency (409 if stale).
  Future<Map<String, dynamic>> update(String entity, String id, Map<String, dynamic> body,
          {required int baseVersion, bool force = false}) async =>
      _map(await client.put('/api/$entity/$id', {...body, 'version': baseVersion},
          query: force ? {'force': 'true'} : null));

  /// DELETE – soft delete on the server.
  Future<void> delete(String entity, String id) => client.delete('/api/$entity/$id');

  /// GET – delta sync: everything changed after [since] (or a full snapshot).
  Future<Map<String, dynamic>> changes(String? since) async =>
      _map(await client.get('/api/sync/changes', query: since == null ? null : {'since': since}));

  static Map<String, dynamic> _map(dynamic json) {
    if (json is Map) return Map<String, dynamic>.from(json);
    throw const FormatException('Expected a JSON object');
  }
}

import 'package:uuid/uuid.dart';

import '../local/local_store.dart';
import '../local/token_storage.dart';
import '../models/app_user.dart';
import '../remote/bingevault_api.dart';

/// Account operations. The token goes to secure storage and the profile is
/// cached locally so a returning user can open the app while offline.
class AuthRepository {
  AuthRepository({required this.api, required this.store, required this.tokens});

  final BingeVaultApi api;
  final LocalStore store;
  final TokenStorage tokens;

  /// Restores a previous session without needing the network.
  Future<AppUser?> restore() async {
    final cached = store.cachedUser;
    if (cached == null) return null;
    final user = AppUser.fromMap(cached);
    if (user.isGuest) return user;
    final token = await tokens.read();
    if (token == null) return null;
    api.token = token;
    return user;
  }

  Future<AppUser> login(String email, String password) async =>
      _startSession(await api.login(email.trim(), password));

  Future<AppUser> register(String name, String email, String password) async =>
      _startSession(await api.register(name.trim(), email.trim(), password));

  /// Guest mode: everything stays on the device. If the guest later creates an
  /// account, their local records are still pending and are uploaded by sync.
  Future<AppUser> continueAsGuest() async {
    final user = AppUser(id: const Uuid().v4(), name: 'Guest', email: 'Local only', isGuest: true);
    await store.setCachedUser(user.toMap());
    return user;
  }

  Future<AppUser> _startSession(Map<String, dynamic> json) async {
    final token = json['token'] as String;
    await tokens.write(token);
    api.token = token;
    final previous = store.cachedUser;
    // A different account on this device must not see the previous person's data.
    // (Guest data is kept so it can be uploaded to the new account.)
    final user = AppUser.fromMap(Map<String, dynamic>.from(json['user'] as Map));
    if (previous != null && previous['is_guest'] != true && previous['id'] != user.id) {
      await store.clearUserData();
    }
    await store.setCachedUser(user.toMap());
    return user;
  }

  /// Refreshes the cached profile from the server (online only).
  Future<AppUser> refreshProfile() async {
    final user = AppUser.fromMap(await api.me());
    await store.setCachedUser(user.toMap());
    return user;
  }

  Future<AppUser> updateProfile(AppUser current, {String? name, int? dailyGoalMinutes}) async {
    if (current.isGuest) {
      final updated = current.copyWith(name: name, dailyGoalMinutes: dailyGoalMinutes);
      await store.setCachedUser(updated.toMap());
      return updated;
    }
    final json = await api.updateProfile({
      'name': ?name?.trim(),
      'daily_goal_minutes': ?dailyGoalMinutes,
    });
    final user = AppUser.fromMap(json);
    await store.setCachedUser(user.toMap());
    return user;
  }

  Future<void> deleteAccount() async {
    await api.deleteAccount();
    await logout();
  }

  Future<void> logout() async {
    await tokens.clear();
    api.token = null;
    await store.clearUserData();
  }
}

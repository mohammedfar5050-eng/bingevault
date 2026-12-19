import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../data/models/app_user.dart';
import '../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, signedOut, signedIn, guest }

/// Session state for the whole app (login, register, guest mode, profile).
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repo);

  final AuthRepository _repo;

  AuthStatus status = AuthStatus.unknown;
  AppUser? user;
  bool busy = false;
  String? error;
  Map<String, String> fieldErrors = const {};

  bool get canSync => status == AuthStatus.signedIn;
  bool get isGuest => status == AuthStatus.guest;

  Future<void> restore() async {
    user = await _repo.restore();
    status = user == null ? AuthStatus.signedOut : (user!.isGuest ? AuthStatus.guest : AuthStatus.signedIn);
    notifyListeners();
  }

  Future<bool> login(String email, String password) => _run(() => _repo.login(email, password));

  Future<bool> register(String name, String email, String password) =>
      _run(() => _repo.register(name, email, password));

  Future<bool> continueAsGuest() => _run(_repo.continueAsGuest);

  Future<bool> _run(Future<AppUser> Function() action) async {
    busy = true;
    error = null;
    fieldErrors = const {};
    notifyListeners();
    try {
      user = await action();
      status = user!.isGuest ? AuthStatus.guest : AuthStatus.signedIn;
      return true;
    } on ApiException catch (e) {
      error = e.type == ApiErrorType.network
          ? 'Cannot reach the BingeVault server. Check your connection or the server address.'
          : e.userMessage;
      fieldErrors = e.fieldErrors;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Returns an error message, or null on success.
  Future<String?> updateProfile({String? name, int? dailyGoalMinutes}) async {
    if (user == null) return 'Not signed in';
    try {
      user = await _repo.updateProfile(user!, name: name, dailyGoalMinutes: dailyGoalMinutes);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.isConnectivityProblem ? 'Profile changes need a connection. Please try again when online.' : e.userMessage;
    }
  }

  Future<void> refreshProfile() async {
    if (!canSync) return;
    try {
      user = await _repo.refreshProfile();
      notifyListeners();
    } on ApiException {
      // keep cached profile
    }
  }

  Future<String?> deleteAccount() async {
    try {
      await _repo.deleteAccount();
      _signedOut();
      return null;
    } on ApiException catch (e) {
      return e.userMessage;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    _signedOut();
  }

  /// Called when the server rejects the stored token.
  Future<void> sessionExpired() async {
    await _repo.tokens.clear();
    status = AuthStatus.signedOut;
    error = 'Your session expired. Please sign in again – unsynced changes are kept on this device.';
    notifyListeners();
  }

  void _signedOut() {
    user = null;
    status = AuthStatus.signedOut;
    notifyListeners();
  }
}

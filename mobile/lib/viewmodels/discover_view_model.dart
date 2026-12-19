import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../core/network/connectivity_service.dart';
import '../data/models/tv_show.dart';
import '../data/models/vault_title.dart';
import '../data/repositories/discover_repository.dart';
import '../data/repositories/vault_repository.dart';

enum DiscoverState { idle, loading, loaded, error }

/// Search state for the Discover screen (TVmaze).
class DiscoverViewModel extends ChangeNotifier {
  DiscoverViewModel(this._repo, this._vault, this._connectivity) {
    _vault.addListener(notifyListeners); // refresh "already in vault" ticks
  }

  final DiscoverRepository _repo;
  final VaultRepository _vault;
  final ConnectivityService _connectivity;
  Timer? _debounce;
  int _requestId = 0;

  DiscoverState state = DiscoverState.idle;
  String query = '';
  List<TvShow> results = const [];
  bool fromCache = false;
  DateTime? cachedAt;
  String? error;

  List<String> get recentQueries => _repo.recentQueries;
  static const suggestions = ['Anime', 'Comedy', 'Thriller', 'Korean', 'Documentary', 'Fantasy'];

  /// Debounced so typing "breaking" does not send 8 requests.
  void onQueryChanged(String value) {
    query = value;
    _debounce?.cancel();
    if (value.trim().length < 2) {
      state = DiscoverState.idle;
      results = const [];
      notifyListeners();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () => search(value));
  }

  Future<void> search(String value) async {
    final q = value.trim();
    if (q.isEmpty) return;
    query = q;
    final id = ++_requestId;
    state = DiscoverState.loading;
    error = null;
    notifyListeners();
    try {
      final result = await _repo.search(q, online: _connectivity.status != NetworkStatus.offline);
      if (id != _requestId) return; // a newer search has started
      results = result.data;
      fromCache = result.fromCache;
      cachedAt = result.cachedAt;
      state = DiscoverState.loaded;
    } on ApiException catch (e) {
      if (id != _requestId) return;
      error = e.message;
      state = DiscoverState.error;
    }
    notifyListeners();
  }

  Future<TvShow> details(TvShow show) =>
      _repo.details(show, online: _connectivity.status != NetworkStatus.offline);

  VaultTitle? inVault(TvShow show) {
    for (final t in _vault.titles()) {
      if (t.tvmazeId == show.id) return t;
    }
    return null;
  }

  @override
  void dispose() {
    _vault.removeListener(notifyListeners);
    _debounce?.cancel();
    super.dispose();
  }
}

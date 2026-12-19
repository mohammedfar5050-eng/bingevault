import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

enum NetworkStatus {
  checking('Checking connection…'),
  online('Online'),
  offline('Offline'),
  serverUnreachable('Server unreachable');

  const NetworkStatus(this.label);
  final String label;
}

/// Decides whether the app should talk to the backend.
///
/// `connectivity_plus` only reports whether a network interface is up, so when
/// it says "connected" we also call `GET /api/health` to make sure the API is
/// really reachable (captive portals, server down, wrong address…).
/// The user can also force offline mode from Settings, which is handy for
/// demonstrating the offline features.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService({
    required this._healthCheck,
    this._connectivity,
    this._forceOffline = false,
  });

  final Future<bool> Function() _healthCheck;
  final Connectivity? _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _retryTimer;

  NetworkStatus _status = NetworkStatus.checking;
  bool _forceOffline;
  final _backOnline = StreamController<void>.broadcast();

  NetworkStatus get status => _status;
  bool get isOnline => _status == NetworkStatus.online;
  bool get forceOffline => _forceOffline;

  /// Emits every time the app goes from not-online to online – the sync
  /// engine listens to this to flush offline changes automatically.
  Stream<void> get onBackOnline => _backOnline.stream;

  Future<void> start() async {
    _sub = (_connectivity ?? Connectivity()).onConnectivityChanged.listen((_) => refresh());
    await refresh();
  }

  set forceOffline(bool value) {
    _forceOffline = value;
    refresh();
  }

  Future<NetworkStatus> refresh() async {
    NetworkStatus next;
    if (_forceOffline) {
      next = NetworkStatus.offline;
    } else {
      List<ConnectivityResult> links;
      try {
        links = await (_connectivity ?? Connectivity()).checkConnectivity();
      } catch (_) {
        links = const [ConnectivityResult.other]; // plugin unavailable (e.g. tests) – try the API anyway
      }
      if (links.every((r) => r == ConnectivityResult.none)) {
        next = NetworkStatus.offline;
      } else {
        bool healthy;
        try {
          healthy = await _healthCheck();
        } catch (_) {
          healthy = false;
        }
        next = healthy ? NetworkStatus.online : NetworkStatus.serverUnreachable;
      }
    }
    _setStatus(next);
    return next;
  }

  void _setStatus(NetworkStatus next) {
    final wasOnline = isOnline;
    if (next != _status) {
      _status = next;
      notifyListeners();
    }
    if (!wasOnline && isOnline) _backOnline.add(null);

    // While the API is unreachable keep probing in the background.
    _retryTimer?.cancel();
    if (!isOnline && !_forceOffline) {
      _retryTimer = Timer(const Duration(seconds: 20), refresh);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _retryTimer?.cancel();
    _backOnline.close();
    super.dispose();
  }
}

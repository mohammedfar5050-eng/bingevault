import 'package:material_ui/material_ui.dart';

import '../core/network/connectivity_service.dart';
import '../data/local/local_store.dart';

/// App preferences: theme, server address and the "work offline" switch.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._store, this._connectivity);

  final LocalStore _store;
  final ConnectivityService _connectivity;

  ThemeMode get themeMode => ThemeMode.values.byName(_store.meta<String>('theme_mode') ?? ThemeMode.system.name);
  String get apiBaseUrl => _store.apiBaseUrl;
  bool get forceOffline => _connectivity.forceOffline;

  Future<void> setThemeMode(ThemeMode mode) async {
    await _store.setMeta('theme_mode', mode.name);
    notifyListeners();
  }

  Future<void> setApiBaseUrl(String url) async {
    await _store.setApiBaseUrl(url.trim().replaceAll(RegExp(r'/+$'), ''));
    notifyListeners();
    await _connectivity.refresh();
  }

  Future<void> setForceOffline(bool value) async {
    await _store.setMeta('force_offline', value);
    _connectivity.forceOffline = value;
    notifyListeners();
  }
}

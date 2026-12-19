import 'dart:async';

import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/network/connectivity_service.dart';
import 'data/local/local_store.dart';
import 'data/local/token_storage.dart';
import 'data/remote/bingevault_api.dart';
import 'data/remote/tvmaze_api.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/discover_repository.dart';
import 'data/repositories/vault_repository.dart';
import 'data/sync/sync_service.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/dashboard_view_model.dart';
import 'viewmodels/discover_view_model.dart';
import 'viewmodels/log_view_model.dart';
import 'viewmodels/planner_view_model.dart';
import 'viewmodels/settings_view_model.dart';
import 'viewmodels/vault_view_model.dart';

/// Composition root: builds every layer once and hands it to Provider.
///
///   Views  ──watch──▶  ViewModels (ChangeNotifier)
///                        │
///                        ▼
///                   Repositories ──▶ LocalStore (Hive)     [offline source of truth]
///                        │
///                   SyncService  ──▶ BingeVaultApi (REST)  [when online]
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final store = LocalStore();
  await store.open();

  final api = BingeVaultApi(ApiClient(baseUrl: () => store.apiBaseUrl));
  final tvmaze = TvmazeApi(ApiClient(baseUrl: () => AppConfig.tvmazeBaseUrl));
  final connectivity = ConnectivityService(
    healthCheck: api.health,
    forceOffline: store.meta<bool>('force_offline') ?? false,
  );

  final vault = VaultRepository(store);
  final authRepo = AuthRepository(api: api, store: store, tokens: SecureTokenStorage());
  final discoverRepo = DiscoverRepository(api: tvmaze, store: store);

  final auth = AuthViewModel(authRepo);
  final sync = SyncService(
    api: api,
    store: store,
    vault: vault,
    connectivity: connectivity,
    isSyncEnabled: () => auth.canSync,
  );
  vault.onLocalChange = sync.scheduleSync;
  sync.onUnauthorized = auth.sessionExpired;

  await auth.restore();
  // Whenever a user becomes signed in (login, register, restore) pull/push data.
  auth.addListener(() {
    if (auth.canSync) unawaited(sync.sync());
  });
  unawaited(connectivity.start().then((_) {
    sync.sync();
    auth.refreshProfile();
  }));

  runApp(MultiProvider(
    providers: [
      Provider.value(value: store),
      ChangeNotifierProvider.value(value: connectivity),
      ChangeNotifierProvider.value(value: vault),
      ChangeNotifierProvider.value(value: sync),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider(create: (_) => SettingsViewModel(store, connectivity)),
      ChangeNotifierProvider(create: (_) => VaultViewModel(vault)),
      ChangeNotifierProvider(create: (_) => DashboardViewModel(vault)),
      ChangeNotifierProvider(create: (_) => LogViewModel(vault)),
      ChangeNotifierProvider(create: (_) => PlannerViewModel(vault)),
      ChangeNotifierProvider(create: (_) => DiscoverViewModel(discoverRepo, vault, connectivity)),
    ],
    child: const BingeVaultApp(),
  ));
}

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/settings_view_model.dart';
import 'views/screens/auth/login_screen.dart';
import 'views/screens/home_shell.dart';
import 'views/screens/splash_screen.dart';
import 'views/screens/sync_center_screen.dart';
import 'views/widgets/sync_status_banner.dart';

class BingeVaultApp extends StatelessWidget {
  const BingeVaultApp({super.key});

  static final navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsViewModel>();
    return MaterialApp(
      title: 'BingeVault',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      navigatorKey: navigatorKey,
      // The connectivity / sync banner sits above every screen.
      builder: (context, child) => SyncBannerHost(
        onTap: () => navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const SyncCenterScreen())),
        child: child!,
      ),
      home: const AuthGate(),
    );
  }
}

/// Shows the splash, login flow or main app depending on the session.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthViewModel, AuthStatus>((a) => a.status);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: switch (status) {
        AuthStatus.unknown => const SplashScreen(),
        AuthStatus.signedOut => const LoginScreen(),
        AuthStatus.signedIn || AuthStatus.guest => const HomeShell(),
      },
    );
  }
}

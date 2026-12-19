import 'package:material_ui/material_ui.dart';

import '../widgets/sync_status_banner.dart';
import 'dashboard_screen.dart';
import 'discover_screen.dart';
import 'planner_screen.dart';
import 'sync_center_screen.dart';
import 'vault_screen.dart';
import 'watch_log_screen.dart';

/// Bottom-navigation shell holding the five main tabs. Tabs are kept alive in
/// an IndexedStack so scroll positions and search text survive tab switches.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static void goToTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_HomeShellState>()?.select(index);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void select(int i) => setState(() => _index = i);

  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard_rounded), label: 'Home'),
    NavigationDestination(icon: Icon(Icons.video_library_outlined), selectedIcon: Icon(Icons.video_library_rounded), label: 'Vault'),
    NavigationDestination(icon: Icon(Icons.travel_explore_outlined), selectedIcon: Icon(Icons.travel_explore_rounded), label: 'Discover'),
    NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note_rounded), label: 'Planner'),
    NavigationDestination(icon: Icon(Icons.history_edu_outlined), selectedIcon: Icon(Icons.history_edu_rounded), label: 'Log'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        SyncStatusBanner(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SyncCenterScreen())),
        ),
        Expanded(
          child: IndexedStack(index: _index, children: const [
            DashboardScreen(),
            VaultScreen(),
            DiscoverScreen(),
            PlannerScreen(),
            WatchLogScreen(),
          ]),
        ),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: select,
        destinations: _destinations,
      ),
    );
  }
}

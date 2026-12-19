import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/auth_view_model.dart';
import '../widgets/sync_status_banner.dart';
import 'settings_screen.dart';
import 'sync_center_screen.dart';

/// App bar used by every tab: title, sync badge and profile avatar.
class TabAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TabAppBar({super.key, required this.title, this.actions = const []});
  final String title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    return AppBar(
      title: Text(title),
      actions: [
        ...actions,
        SyncBadge(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SyncCenterScreen())),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12, left: 4),
          child: Tooltip(
            message: 'Profile & settings',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text(user?.initials ?? '?',
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../data/sync/sync_service.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/settings_view_model.dart';
import '../widgets/common.dart';
import 'auth/register_screen.dart';
import 'auth/server_settings_sheet.dart';
import 'sync_center_screen.dart';

/// Profile (name, daily goal), appearance, connection and account actions.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final controller = TextEditingController(text: auth.user?.name);
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your name'),
        content: Form(
          key: formKey,
          child: TextFormField(controller: controller, autofocus: true, validator: Validators.name),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, controller.text.trim());
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || !context.mounted) return;
    final error = await auth.updateProfile(name: name);
    if (context.mounted) showSnack(context, error ?? 'Name updated', error: error != null);
  }

  Future<void> _editGoal(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    var goal = (auth.user?.dailyGoalMinutes ?? 120).toDouble();
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Daily viewing goal'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(Fmt.minutes(goal.round()), style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            Slider(value: goal, min: 10, max: 480, divisions: 47, onChanged: (v) => setState(() => goal = v)),
            const Text('Shown as the dashed line on your weekly chart.'),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, goal.round()), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    final error = await auth.updateProfile(dailyGoalMinutes: result);
    if (context.mounted) showSnack(context, error ?? 'Daily goal updated', error: error != null);
  }

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final pending = context.read<SyncService>().pendingCount;
    final ok = await confirmDialog(
      context,
      title: auth.isGuest ? 'Leave guest mode?' : 'Sign out?',
      message: auth.isGuest
          ? 'Your guest vault on this device will be erased.'
          : pending > 0
              ? '$pending change(s) have not synced yet and will be lost. Sync first if you can.'
              : 'Your vault is safely stored on the server.',
      confirm: auth.isGuest ? 'Erase & leave' : 'Sign out',
    );
    if (!ok || !context.mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    await auth.logout();
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final ok = await confirmDialog(context,
        title: 'Delete account?',
        message: 'This permanently deletes your account and every title, session and plan on the server.',
        confirm: 'Delete forever');
    if (!ok || !context.mounted) return;
    final auth = context.read<AuthViewModel>();
    final navigator = Navigator.of(context);
    final error = await auth.deleteAccount();
    if (error != null) {
      if (context.mounted) showSnack(context, error, error: true);
      return;
    }
    navigator.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final settings = context.watch<SettingsViewModel>();
    final user = auth.user;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: scheme.primary,
                child: Text(user?.initials ?? '?', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user?.name ?? '', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  Text(user?.email ?? '', style: TextStyle(color: scheme.onSurfaceVariant)),
                ]),
              ),
            ]),
          ),
        ),
        if (auth.isGuest) ...[
          const SizedBox(height: 12),
          Card(
            color: scheme.secondaryContainer,
            child: ListTile(
              leading: const Icon(Icons.cloud_upload_rounded),
              title: const Text('Back up your vault'),
              subtitle: const Text('Create an account – your guest data will be uploaded.'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
            ),
          ),
        ],
        const SectionHeader('Profile'),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.badge_rounded),
              title: const Text('Name'),
              subtitle: Text(user?.name ?? ''),
              trailing: const Icon(Icons.edit_rounded),
              onTap: () => _editName(context),
            ),
            ListTile(
              leading: const Icon(Icons.flag_circle_rounded),
              title: const Text('Daily viewing goal'),
              subtitle: Text(Fmt.minutes(user?.dailyGoalMinutes ?? 120)),
              trailing: const Icon(Icons.edit_rounded),
              onTap: () => _editGoal(context),
            ),
          ]),
        ),
        const SectionHeader('Appearance'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_rounded)),
                ButtonSegment(value: ThemeMode.system, label: Text('Auto'), icon: Icon(Icons.brightness_auto_rounded)),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_rounded)),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) => settings.setThemeMode(s.first),
            ),
          ),
        ),
        const SectionHeader('Data & connection'),
        Card(
          child: Column(children: [
            SwitchListTile(
              secondary: const Icon(Icons.airplanemode_active_rounded),
              title: const Text('Work offline'),
              subtitle: const Text('Pause all network use; changes queue on the device'),
              value: settings.forceOffline,
              onChanged: settings.setForceOffline,
            ),
            ListTile(
              leading: const Icon(Icons.sync_rounded),
              title: const Text('Sync Center'),
              subtitle: const Text('Pending changes and conflict log'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SyncCenterScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.dns_rounded),
              title: const Text('Server address'),
              subtitle: Text(settings.apiBaseUrl),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showServerSettingsSheet(context),
            ),
          ]),
        ),
        const SectionHeader('Account'),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: Text(auth.isGuest ? 'Leave guest mode' : 'Sign out'),
              onTap: () => _logout(context),
            ),
            if (!auth.isGuest)
              ListTile(
                leading: Icon(Icons.delete_forever_rounded, color: scheme.error),
                title: Text('Delete account', style: TextStyle(color: scheme.error)),
                onTap: () => _deleteAccount(context),
              ),
          ]),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text('BingeVault 1.0.0 · Show data from TVmaze.com (CC BY-SA)',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
        ),
      ]),
    );
  }
}

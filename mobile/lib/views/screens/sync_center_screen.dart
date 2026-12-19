import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/connectivity_service.dart';
import '../../core/utils/formatters.dart';
import '../../data/local/local_store.dart';
import '../../data/models/conflict_entry.dart';
import '../../data/models/sync_state.dart';
import '../../data/sync/sync_service.dart';
import '../../viewmodels/auth_view_model.dart';
import '../widgets/common.dart';

/// Shows connection state, what is waiting to upload, the last sync result
/// and every conflict that was resolved automatically.
class SyncCenterScreen extends StatelessWidget {
  const SyncCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final net = context.watch<ConnectivityService>();
    final sync = context.watch<SyncService>();
    final auth = context.watch<AuthViewModel>();
    final store = context.read<LocalStore>();
    final scheme = Theme.of(context).colorScheme;
    final conflicts = sync.conflicts;
    final report = sync.lastReport;

    Color statusColor() => switch (net.status) {
          NetworkStatus.online => const Color(0xFF2F9E44),
          NetworkStatus.checking => scheme.outline,
          _ => scheme.error,
        };

    return Scaffold(
      appBar: AppBar(title: const Text('Sync Center')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(net.isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded, color: statusColor(), size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(auth.isGuest ? 'Guest mode (local only)' : net.status.label,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    Text(store.apiBaseUrl, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                  ]),
                ),
              ]),
              const Divider(height: 28),
              _Row('Last successful sync', Fmt.timeAgo(sync.lastSyncAt)),
              _Row('Changes waiting', '${sync.pendingCount}'),
              if (report != null)
                _Row('Last run', '${report.pushed} sent · ${report.pulled} received · ${report.conflicts} conflicts'),
              if (sync.lastError != null) ...[
                const SizedBox(height: 8),
                Text(sync.lastError!, style: TextStyle(color: scheme.error)),
              ],
              const SizedBox(height: 14),
              if (auth.isGuest)
                Text('Create an account from Settings to back up and sync your vault. Everything you add as a guest will be uploaded.',
                    style: TextStyle(color: scheme.onSurfaceVariant))
              else
                FilledButton.icon(
                  onPressed: sync.phase == SyncPhase.syncing
                      ? null
                      : () async {
                          final status = await net.refresh();
                          if (!context.mounted) return;
                          if (status != NetworkStatus.online) {
                            showSnack(context, 'Cannot sync: ${status.label.toLowerCase()}', error: true);
                            return;
                          }
                          final r = await sync.sync();
                          if (context.mounted && r != null) {
                            showSnack(context, 'Sync complete: ${r.pushed} sent, ${r.pulled} received');
                          }
                        },
                  icon: sync.phase == SyncPhase.syncing
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.sync_rounded),
                  label: const Text('Sync now'),
                ),
            ]),
          ),
        ),
        const SectionHeader('Waiting to upload'),
        ..._pendingTiles(context, store),
        SectionHeader('Conflict log', action: conflicts.isEmpty ? null : 'Clear', onAction: sync.clearConflicts),
        if (conflicts.isEmpty)
          Text('No conflicts. When the same record is edited on two devices, the newest change wins and it is listed here.',
              style: TextStyle(color: scheme.onSurfaceVariant))
        else
          ...conflicts.map((c) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(
                    switch (c.resolution) {
                      ConflictResolution.localWins => Icons.phone_android_rounded,
                      ConflictResolution.serverWins => Icons.cloud_rounded,
                      ConflictResolution.serverDeleted => Icons.delete_sweep_rounded,
                    },
                    color: scheme.primary,
                  ),
                  title: Text(c.label),
                  subtitle: Text('${c.resolution.description}\n${Fmt.timeAgo(c.at)}'),
                  isThreeLine: true,
                ),
              )),
      ]),
    );
  }

  List<Widget> _pendingTiles(BuildContext context, LocalStore store) {
    final scheme = Theme.of(context).colorScheme;
    final tiles = <Widget>[];
    const labels = {LocalStore.titles: 'Title', LocalStore.sessions: 'Watch session', LocalStore.plans: 'Binge plan'};
    for (final entity in LocalStore.entityBoxes) {
      for (final r in store.pending(entity)) {
        final state = SyncState.parse(r['_sync']);
        final (icon, verb) = switch (state) {
          SyncState.pendingCreate => (Icons.add_circle_outline_rounded, 'POST · new'),
          SyncState.pendingUpdate => (Icons.edit_outlined, 'PUT · edited'),
          SyncState.pendingDelete => (Icons.delete_outline_rounded, 'DELETE · removed'),
          SyncState.synced => (Icons.check_rounded, ''),
        };
        var name = r['name'] as String?;
        if (name == null) {
          final t = store.get(LocalStore.titles, r['title_id'] as String? ?? '');
          name = t?['name'] as String? ?? '';
        }
        tiles.add(ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: const Color(0xFFE67700)),
          title: Text('${labels[entity]} · $name'),
          subtitle: Text(r['_sync_error'] as String? ?? verb,
              style: TextStyle(color: r['_sync_error'] != null ? scheme.error : null)),
        ));
      }
    }
    if (tiles.isEmpty) {
      tiles.add(Text('Everything is up to date.', style: TextStyle(color: scheme.onSurfaceVariant)));
    }
    return tiles;
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
          Flexible(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}

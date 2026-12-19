import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/sync_state.dart';
import '../../data/models/watch_session.dart';
import '../../viewmodels/log_view_model.dart';
import '../widgets/common.dart';
import '../widgets/poster_image.dart';
import 'session_form_screen.dart';
import 'shared_app_bar.dart';

/// Log tab: a diary of watch sessions grouped by day, filterable by mood.
class WatchLogScreen extends StatelessWidget {
  const WatchLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogViewModel>();
    final groups = vm.grouped;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: const TabAppBar(title: 'Watch Log'),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'log-fab',
        onPressed: vm.loggableTitles.isEmpty
            ? () => showSnack(context, 'Add a title to your vault first')
            : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SessionFormScreen())),
        icon: const Icon(Icons.playlist_add_rounded),
        label: const Text('Log session'),
      ),
      body: Column(children: [
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: const Text('All moods'),
                  selected: vm.moodFilter == null,
                  showCheckmark: false,
                  onSelected: (_) => vm.setMoodFilter(null),
                ),
              ),
              for (final m in Mood.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text('${m.emoji} ${m.label}'),
                    selected: vm.moodFilter == m,
                    showCheckmark: false,
                    onSelected: (_) => vm.setMoodFilter(vm.moodFilter == m ? null : m),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: groups.isEmpty
              ? const EmptyState(
                  icon: Icons.history_edu_rounded,
                  title: 'No sessions logged',
                  message: 'Log what you watched to build your streak and weekly chart.')
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  children: [
                    Text('${vm.sessions.length} sessions · ${Fmt.minutes(vm.totalMinutes)} total',
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                    for (final g in groups) ...[
                      SectionHeader(Fmt.relativeDay(g.key) == Fmt.date(g.key) ? Fmt.date(g.key) : '${Fmt.relativeDay(g.key)} · ${Fmt.date(g.key)}'),
                      for (final s in g.value) _SessionTile(session: s),
                    ],
                  ],
                ),
        ),
      ]),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session});
  final WatchSession session;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<LogViewModel>();
    final title = vm.titleFor(session.titleId);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey(session.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(color: scheme.error, borderRadius: BorderRadius.circular(20)),
          child: const Icon(Icons.delete_rounded, color: Colors.white),
        ),
        confirmDismiss: (_) => confirmDialog(context,
            title: 'Delete this session?', message: 'Its episodes will be taken off the title\'s progress.'),
        onDismissed: (_) {
          vm.delete(session.id);
          showSnack(context, 'Session deleted');
        },
        child: Card(
          child: ListTile(
            leading: PosterImage(url: title?.posterUrl, title: title?.name ?? '?', width: 36, radius: 8),
            title: Row(children: [
              Flexible(child: Text(title?.name ?? 'Unknown title', maxLines: 1, overflow: TextOverflow.ellipsis)),
              if (session.syncState != SyncState.synced) ...[const SizedBox(width: 6), const PendingDot()],
            ]),
            subtitle: Text(
              [
                '${session.episodes} ep',
                Fmt.minutes(session.minutes),
                if (session.note != null && session.note!.isNotEmpty) session.note!,
              ].join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: session.mood == null
                ? null
                : Tooltip(message: session.mood!.label, child: Text(session.mood!.emoji, style: const TextStyle(fontSize: 24))),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SessionFormScreen(existing: session))),
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/sync_state.dart';
import '../../data/models/vault_title.dart';
import '../../data/repositories/vault_repository.dart';
import '../../viewmodels/dashboard_view_model.dart';
import '../../viewmodels/vault_view_model.dart';
import '../widgets/binge_calendar_strip.dart';
import '../widgets/common.dart';
import '../widgets/episode_stepper.dart';
import '../widgets/poster_image.dart';
import '../widgets/progress_ring.dart';
import '../widgets/rating_bar.dart';
import '../widgets/status_style.dart';
import 'plan_form_screen.dart';
import 'session_form_screen.dart';
import 'title_form_screen.dart';

/// Everything about one title: progress, rating, status, plan and log.
class TitleDetailScreen extends StatelessWidget {
  const TitleDetailScreen({super.key, required this.titleId});
  final String titleId;

  Future<void> _delete(BuildContext context, VaultTitle t) async {
    final ok = await confirmDialog(context,
        title: 'Delete "${t.name}"?', message: 'This also deletes its watch log entries and binge plan.');
    if (!ok || !context.mounted) return;
    await context.read<VaultViewModel>().delete(t.id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    showSnack(context, '"${t.name}" deleted');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<VaultViewModel>();
    final repo = context.watch<VaultRepository>();
    final t = vm.byId(titleId);
    if (t == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.inventory_2_outlined, title: 'Title not found', message: 'It may have been deleted on another device.'),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final plan = repo.planForTitle(t.id);
    final sessions = repo.sessions(titleId: t.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TitleFormScreen(existing: t))),
          ),
          IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _delete(context, t)),
        ],
      ),
      floatingActionButton: t.isFinished
          ? null
          : FloatingActionButton.extended(
              heroTag: 'detail-fab',
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => SessionFormScreen(initialTitleId: t.id))),
              icon: const Icon(Icons.playlist_add_check_rounded),
              label: const Text('Log session'),
            ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Hero(tag: 'poster-${t.id}', child: PosterImage(url: t.posterUrl, title: t.name, width: 110)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                [t.kind.label, if (t.platform != null) t.platform!, '${Fmt.minutes(t.episodeRuntime)}${t.kind == TitleKind.series ? '/ep' : ''}']
                    .join(' · '),
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                StatusChip(t.status),
                for (final g in t.genreList.take(3))
                  Chip(label: Text(g), visualDensity: VisualDensity.compact, padding: EdgeInsets.zero),
              ]),
              const SizedBox(height: 10),
              RatingBar(value: t.rating, size: 28, onChanged: (r) => r == null ? vm.save(t.copyWith(rating: () => null)) : vm.rate(t, r)),
              if (t.syncState != SyncState.synced)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    const PendingDot(),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(t.syncError ?? 'Saved on device · waiting to sync',
                          style: TextStyle(fontSize: 12, color: t.syncError != null ? scheme.error : scheme.onSurfaceVariant)),
                    ),
                  ]),
                ),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              ProgressRing(progress: t.progress, size: 88, strokeWidth: 9, semanticsLabel: 'Episode progress'),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.isFinished ? 'Finished! 🎉' : '${Fmt.minutes(t.remainingMinutes)} left',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  Text(t.kind == TitleKind.series ? '${t.remainingEpisodes} episodes to go' : 'Feature film',
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 10),
                  FittedBox(
                    child: EpisodeStepper(
                      value: t.watchedEpisodes,
                      max: t.totalEpisodes,
                      onChanged: (v) => vm.stepEpisodes(t, v - t.watchedEpisodes),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
        const SectionHeader('Status'),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<WatchStatus>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              for (final s in WatchStatus.values)
                ButtonSegment(value: s, label: FittedBox(child: Text(s.label)), tooltip: s.label),
            ],
            selected: {t.status},
            onSelectionChanged: (s) => vm.setStatus(t, s.first),
          ),
        ),
        SectionHeader('Binge plan',
            action: plan == null ? null : 'Edit',
            onAction: plan == null
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlanFormScreen(existing: plan)))),
        if (plan == null)
          Card(
            child: ListTile(
              leading: Icon(Icons.event_available_rounded, color: scheme.primary),
              title: const Text('When will you finish?'),
              subtitle: const Text('Create a plan to get a finish date'),
              trailing: const Icon(Icons.chevron_right_rounded),
              enabled: !t.isFinished,
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => PlanFormScreen(initialTitleId: t.id))),
            ),
          )
        else
          Builder(builder: (context) {
            final p = DashboardViewModel.project(plan, t);
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    p.finishDate == null
                        ? 'Nothing left to watch'
                        : 'Finish ${Fmt.relativeDay(p.finishDate!).toLowerCase() == 'today' ? 'today' : 'on ${Fmt.date(p.finishDate!)}'}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                      '${plan.daysLabel} · ${Fmt.minutes(plan.minutesPerDay)} per day · ${p.sessionsNeeded} sessions${plan.active ? '' : ' · paused'}',
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 12),
                  BingeCalendarStrip(projection: p),
                ]),
              ),
            );
          }),
        SectionHeader('Watch log (${sessions.length})'),
        if (sessions.isEmpty)
          Text('No sessions logged yet.', style: TextStyle(color: scheme.onSurfaceVariant))
        else
          ...sessions.take(5).map((s) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text(s.mood?.emoji ?? '🎬')),
                title: Text('${s.episodes} ep · ${Fmt.minutes(s.minutes)}'),
                subtitle: Text(s.note?.isNotEmpty == true ? s.note! : Fmt.relativeDay(s.watchedOn)),
                trailing: Text(Fmt.date(s.watchedOn), style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SessionFormScreen(existing: s))),
              )),
        if (t.notes != null && t.notes!.isNotEmpty) ...[
          const SectionHeader('Notes'),
          Text(t.notes!),
        ],
      ]),
    );
  }
}

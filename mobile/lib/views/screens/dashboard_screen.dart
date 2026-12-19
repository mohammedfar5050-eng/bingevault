import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/vault_title.dart';
import '../../data/sync/sync_service.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/dashboard_view_model.dart';
import '../widgets/common.dart';
import '../widgets/poster_image.dart';
import '../widgets/progress_ring.dart';
import '../widgets/status_style.dart';
import '../widgets/weekly_bar_chart.dart';
import 'home_shell.dart';
import 'shared_app_bar.dart';
import 'title_detail_screen.dart';
import 'title_form_screen.dart';

/// Home tab: weekly viewing, streak, backlog, continue-watching and upcoming finishes.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DashboardViewModel>();
    final user = context.watch<AuthViewModel>().user;
    final scheme = Theme.of(context).colorScheme;
    final goal = user?.dailyGoalMinutes ?? 120;
    final firstName = (user?.name ?? '').split(' ').first;

    return Scaffold(
      appBar: const TabAppBar(title: 'BingeVault'),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'dash-fab',
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TitleFormScreen())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add title'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<SyncService>().sync(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            Text('${_greeting()}${firstName.isEmpty ? '' : ', $firstName'} 🍿',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              vm.isEmpty
                  ? 'Add your first show to start planning.'
                  : '${Fmt.hours(vm.backlogHours)} of watching left in your vault.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('This week', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(Fmt.minutes(vm.minutesThisWeek),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.primary, fontWeight: FontWeight.w800)),
                  ]),
                  WeeklyBarChart(minutes: vm.weekMinutes, goalMinutes: goal),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.92,
              children: [
                StatTile(
                    icon: Icons.local_fire_department_rounded,
                    label: 'day streak',
                    value: '${vm.streak}',
                    color: const Color(0xFFE8590C)),
                StatTile(
                    icon: Icons.play_circle_fill_rounded,
                    label: 'watching',
                    value: '${vm.statusCounts[WatchStatus.watching]}',
                    color: WatchStatus.watching.color),
                StatTile(
                    icon: Icons.emoji_events_rounded,
                    label: 'completed',
                    value: '${vm.statusCounts[WatchStatus.completed]}',
                    color: WatchStatus.completed.color),
              ],
            ),
            if (vm.topMood != null) ...[
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: Text(vm.topMood!.emoji, style: const TextStyle(fontSize: 28)),
                  title: Text('Your recent vibe: ${vm.topMood!.label}'),
                  subtitle: const Text('Most common mood in your last 20 sessions'),
                ),
              ),
            ],
            SectionHeader('Continue watching',
                action: vm.continueWatching.isEmpty ? null : 'See vault', onAction: () => HomeShell.goToTab(context, 1)),
            if (vm.continueWatching.isEmpty)
              const _Hint(icon: Icons.play_circle_outline_rounded, text: 'Titles you are watching appear here.')
            else
              SizedBox(
                height: 212,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: vm.continueWatching.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) => _ContinueCard(title: vm.continueWatching[i]),
                ),
              ),
            SectionHeader('Finishing soon',
                action: 'Planner', onAction: () => HomeShell.goToTab(context, 3)),
            if (vm.upcomingPlans.isEmpty)
              const _Hint(icon: Icons.event_available_rounded, text: 'Create a binge plan to see when you will finish.')
            else
              ...vm.upcomingPlans.take(3).map((o) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: PosterImage(url: o.title.posterUrl, title: o.title.name, width: 36, radius: 8),
                        title: Text(o.title.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${o.plan.daysLabel} · ${Fmt.minutes(o.plan.minutesPerDay)}/day'),
                        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('Finish', style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                          Text(o.projection.finishDate == null ? '—' : Fmt.relativeDay(o.projection.finishDate!),
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                        ]),
                        onTap: () => Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: o.title.id))),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.title});
  final VaultTitle title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: title.id))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            PosterImage(url: title.posterUrl, title: title.name, width: 120),
            Positioned(
              right: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, shape: BoxShape.circle),
                child: ProgressRing(progress: title.progress, size: 40, strokeWidth: 4),
              ),
            ),
          ]),
          const SizedBox(height: 6),
          Text(title.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('Ep ${title.watchedEpisodes + 1} of ${title.totalEpisodes}',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
          title: Text(text, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
      );
}

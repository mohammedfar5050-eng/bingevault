import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../viewmodels/dashboard_view_model.dart';
import '../../viewmodels/planner_view_model.dart';
import '../widgets/binge_calendar_strip.dart';
import '../widgets/common.dart';
import '../widgets/poster_image.dart';
import 'plan_form_screen.dart';
import 'shared_app_bar.dart';

/// Planner tab: every binge plan with its projected finish date.
class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PlannerViewModel>();
    final plans = vm.plans;
    return Scaffold(
      appBar: const TabAppBar(title: 'Binge Planner'),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'plan-fab',
        onPressed: vm.plannableTitles().isEmpty
            ? () => showSnack(context, 'Add an unfinished title to your vault first')
            : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlanFormScreen())),
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('New plan'),
      ),
      body: plans.isEmpty
          ? const EmptyState(
              icon: Icons.event_note_rounded,
              title: 'No binge plans yet',
              message: 'Tell BingeVault how much time you have and on which days – it works out when you will finish.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: plans.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _PlanCard(overview: plans[i]),
            ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.overview});
  final PlanOverview overview;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<PlannerViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final p = overview.plan;
    final t = overview.title;
    final proj = overview.projection;
    return Opacity(
      opacity: p.active ? 1 : 0.6,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlanFormScreen(existing: p))),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                PosterImage(url: t.posterUrl, title: t.name, width: 40, radius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text('${p.daysLabel} · ${Fmt.minutes(p.minutesPerDay)}/day',
                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                  ]),
                ),
                Switch(
                  value: p.active,
                  onChanged: (_) => vm.toggle(p),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _Metric(label: 'Finish', value: proj.finishDate == null ? 'Done' : Fmt.date(proj.finishDate!), highlight: true),
                _Metric(label: 'Sessions', value: '${proj.sessionsNeeded}'),
                _Metric(
                    label: 'Per session',
                    value: proj.episodesPerSession >= 1 ? '${proj.episodesPerSession} ep' : 'Part of 1'),
                _Metric(label: 'Remaining', value: Fmt.minutes(proj.remainingMinutes)),
              ]),
              if (p.active && proj.finishDate != null) ...[
                const SizedBox(height: 12),
                BingeCalendarStrip(projection: proj),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.highlight = false});
  final String label;
  final String value;
  final bool highlight;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: highlight ? Theme.of(context).colorScheme.primary : null)),
        ]),
      );
}

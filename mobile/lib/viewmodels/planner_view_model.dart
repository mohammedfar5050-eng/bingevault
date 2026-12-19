import 'package:flutter/foundation.dart';

import '../core/utils/binge_calculator.dart';
import '../data/models/binge_plan.dart';
import '../data/models/vault_title.dart';
import '../data/repositories/vault_repository.dart';
import 'dashboard_view_model.dart';

/// Binge plans with their projected finish dates.
class PlannerViewModel extends ChangeNotifier {
  PlannerViewModel(this._repo) {
    _repo.addListener(notifyListeners);
  }

  final VaultRepository _repo;

  List<PlanOverview> get plans {
    final out = <PlanOverview>[];
    for (final p in _repo.plans()) {
      final t = _repo.title(p.titleId);
      if (t != null) out.add(PlanOverview(p, t, DashboardViewModel.project(p, t)));
    }
    out.sort((a, b) {
      if (a.plan.active != b.plan.active) return a.plan.active ? -1 : 1;
      return (a.projection.finishDate ?? DateTime(2100)).compareTo(b.projection.finishDate ?? DateTime(2100));
    });
    return out;
  }

  /// Titles that can get a plan: unfinished and not already planned.
  List<VaultTitle> plannableTitles({String? including}) {
    final planned = _repo.plans().map((p) => p.titleId).toSet();
    return _repo
        .titles()
        .where((t) => !t.isFinished && t.status != WatchStatus.dropped)
        .where((t) => t.id == including || !planned.contains(t.id))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  VaultTitle? titleFor(String id) => _repo.title(id);

  BingeProjection preview(VaultTitle t, {required int minutesPerDay, required int daysMask, required DateTime start}) =>
      BingeCalculator.project(
        remainingEpisodes: t.remainingEpisodes,
        episodeRuntime: t.episodeRuntime,
        minutesPerDay: minutesPerDay,
        daysMask: daysMask,
        startDate: start,
      );

  Future<void> save(BingePlan p) => _repo.savePlan(p);
  Future<void> delete(String id) => _repo.deletePlan(id);
  Future<void> toggle(BingePlan p) => _repo.savePlan(BingePlan(
        id: p.id,
        titleId: p.titleId,
        startDate: p.startDate,
        minutesPerDay: p.minutesPerDay,
        daysMask: p.daysMask,
        active: !p.active,
        version: p.version,
      ));

  @override
  void dispose() {
    _repo.removeListener(notifyListeners);
    super.dispose();
  }
}

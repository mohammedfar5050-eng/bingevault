import 'package:flutter/foundation.dart';

import '../core/utils/binge_calculator.dart';
import '../core/utils/insights.dart';
import '../data/models/binge_plan.dart';
import '../data/models/vault_title.dart';
import '../data/models/watch_session.dart';
import '../data/repositories/vault_repository.dart';

/// A plan joined with its title and projected finish date.
class PlanOverview {
  const PlanOverview(this.plan, this.title, this.projection);
  final BingePlan plan;
  final VaultTitle title;
  final BingeProjection projection;
}

/// Summary numbers for the Home dashboard, computed from local data so the
/// dashboard works fully offline.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel(this._repo) {
    _repo.addListener(notifyListeners);
  }

  final VaultRepository _repo;

  List<WatchSession> get _sessions => _repo.sessions();
  List<VaultTitle> get _titles => _repo.titles();

  List<int> get weekMinutes => Insights.lastSevenDays(_sessions);
  int get minutesThisWeek => weekMinutes.fold(0, (a, b) => a + b);
  int get streak => Insights.streak(_sessions);
  Mood? get topMood => Insights.topMood(_sessions.take(20).toList());
  double get backlogHours => Insights.backlogHours(_titles);
  Map<WatchStatus, int> get statusCounts => Insights.statusCounts(_titles);
  bool get isEmpty => _titles.isEmpty;

  List<VaultTitle> get continueWatching =>
      _titles.where((t) => t.status == WatchStatus.watching).take(8).toList();

  List<PlanOverview> get upcomingPlans {
    final out = <PlanOverview>[];
    for (final p in _repo.plans().where((p) => p.active)) {
      final t = _repo.title(p.titleId);
      if (t == null || t.isFinished) continue;
      out.add(PlanOverview(p, t, project(p, t)));
    }
    out.sort((a, b) => (a.projection.finishDate ?? DateTime(2100)).compareTo(b.projection.finishDate ?? DateTime(2100)));
    return out;
  }

  static BingeProjection project(BingePlan p, VaultTitle t) => BingeCalculator.project(
        remainingEpisodes: t.remainingEpisodes,
        episodeRuntime: t.episodeRuntime,
        minutesPerDay: p.minutesPerDay,
        daysMask: p.daysMask,
        startDate: p.startDate,
      );

  @override
  void dispose() {
    _repo.removeListener(notifyListeners);
    super.dispose();
  }
}

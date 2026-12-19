import 'package:flutter/foundation.dart';

import '../data/models/vault_title.dart';
import '../data/models/watch_session.dart';
import '../data/repositories/vault_repository.dart';

/// Watch-log entries grouped by day, with an optional mood filter.
class LogViewModel extends ChangeNotifier {
  LogViewModel(this._repo) {
    _repo.addListener(notifyListeners);
  }

  final VaultRepository _repo;
  Mood? moodFilter;

  List<WatchSession> get sessions =>
      _repo.sessions().where((s) => moodFilter == null || s.mood == moodFilter).toList();

  /// Sessions grouped under their date, newest day first.
  List<MapEntry<DateTime, List<WatchSession>>> get grouped {
    final map = <DateTime, List<WatchSession>>{};
    for (final s in sessions) {
      final d = DateTime(s.watchedOn.year, s.watchedOn.month, s.watchedOn.day);
      map.putIfAbsent(d, () => []).add(s);
    }
    return map.entries.toList()..sort((a, b) => b.key.compareTo(a.key));
  }

  int get totalMinutes => sessions.fold(0, (a, s) => a + s.minutes);

  VaultTitle? titleFor(String id) => _repo.title(id);
  List<VaultTitle> get loggableTitles =>
      _repo.titles().where((t) => t.status != WatchStatus.dropped).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

  void setMoodFilter(Mood? m) {
    moodFilter = m;
    notifyListeners();
  }

  Future<void> save(WatchSession s, {WatchSession? replacing}) => _repo.logSession(s, replacing: replacing);
  Future<void> delete(String id) => _repo.deleteSession(id);

  @override
  void dispose() {
    _repo.removeListener(notifyListeners);
    super.dispose();
  }
}

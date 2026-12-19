import 'package:bingevault/core/utils/insights.dart';
import 'package:bingevault/data/models/binge_plan.dart';
import 'package:bingevault/data/models/sync_state.dart';
import 'package:bingevault/data/models/vault_title.dart';
import 'package:bingevault/data/models/watch_session.dart';
import 'package:flutter_test/flutter_test.dart';

VaultTitle title({int watched = 0, WatchStatus status = WatchStatus.planned}) => VaultTitle(
      id: 't1',
      name: 'Severance',
      kind: TitleKind.series,
      status: status,
      totalEpisodes: 10,
      watchedEpisodes: watched,
      episodeRuntime: 50,
    );

WatchSession session(DateTime day, int minutes, [Mood? mood]) =>
    WatchSession(id: '$day$minutes', titleId: 't1', watchedOn: day, minutes: minutes, episodes: 1, mood: mood);

void main() {
  group('VaultTitle', () {
    test('round-trips through the API map', () {
      final t = title(watched: 3).copyWith(rating: () => 4, platform: () => 'Apple TV+');
      final back = VaultTitle.fromMap({...t.toMap(), LocalKeys.sync: 'pendingUpdate'});
      expect(back.name, 'Severance');
      expect(back.rating, 4);
      expect(back.platform, 'Apple TV+');
      expect(back.syncState, SyncState.pendingUpdate);
      expect(back.remainingMinutes, 7 * 50);
    });

    test('progress rules move status automatically', () {
      expect(title().withProgress(1).status, WatchStatus.watching);
      expect(title(watched: 9, status: WatchStatus.watching).withProgress(10).status, WatchStatus.completed);
      expect(title(watched: 10, status: WatchStatus.completed).withProgress(9).status, WatchStatus.watching);
      expect(title().withProgress(99).watchedEpisodes, 10); // clamped
    });
  });

  test('BingePlan day labels and mask', () {
    final p = BingePlan(id: 'p', titleId: 't', startDate: DateTime(2026, 12, 7), minutesPerDay: 60, daysMask: 0x60);
    expect(p.daysLabel, 'Weekends');
    expect(p.includesWeekday(DateTime.saturday), isTrue);
    expect(p.includesWeekday(DateTime.monday), isFalse);
    expect(p.daysPerWeek, 2);
  });

  test('Mood uses the hyphenated API value', () {
    expect(Mood.mindBlown.apiValue, 'mind-blown');
    expect(Mood.parse('mind-blown'), Mood.mindBlown);
  });

  group('Insights', () {
    final today = DateTime(2026, 12, 19);
    final sessions = [
      session(today, 60, Mood.cozy),
      session(today.subtract(const Duration(days: 1)), 30, Mood.cozy),
      session(today.subtract(const Duration(days: 2)), 45, Mood.hyped),
      session(today.subtract(const Duration(days: 9)), 100),
    ];

    test('last seven days puts today last', () {
      expect(Insights.lastSevenDays(sessions, today: today), [0, 0, 0, 0, 45, 30, 60]);
    });

    test('streak counts consecutive days', () {
      expect(Insights.streak(sessions, today: today), 3);
      expect(Insights.streak(sessions, today: today.add(const Duration(days: 1))), 3); // yesterday still counts
      expect(Insights.streak(sessions, today: today.add(const Duration(days: 3))), 0);
    });

    test('top mood is the most frequent', () {
      expect(Insights.topMood(sessions), Mood.cozy);
    });
  });
}


import 'package:bingevault/core/utils/binge_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Monday 7 December 2026
  final monday = DateTime(2026, 12, 7);

  test('weekend-only plan skips weekdays', () {
    final p = BingeCalculator.project(
      remainingEpisodes: 4,
      episodeRuntime: 45,
      minutesPerDay: 90, // 2 episodes per session
      daysMask: 0x60, // Sat + Sun
      startDate: monday,
      today: monday,
    );
    expect(p.episodesPerSession, 2);
    expect(p.sessionsNeeded, 2);
    expect(p.finishDate, DateTime(2026, 12, 13)); // Sunday
    expect(p.scheduledDays, [DateTime(2026, 12, 12), DateTime(2026, 12, 13)]);
  });

  test('long film is split over several days', () {
    final p = BingeCalculator.project(
      remainingEpisodes: 1,
      episodeRuntime: 166,
      minutesPerDay: 60,
      daysMask: 0x7F,
      startDate: monday,
      today: monday,
    );
    expect(p.episodesPerSession, 0);
    expect(p.sessionsNeeded, 3); // 166 / 60 rounded up
    expect(p.finishDate, DateTime(2026, 12, 9));
  });

  test('past start dates are projected from today', () {
    final p = BingeCalculator.project(
      remainingEpisodes: 1,
      episodeRuntime: 30,
      minutesPerDay: 30,
      daysMask: 0x7F,
      startDate: DateTime(2026, 1, 1),
      today: monday,
    );
    expect(p.finishDate, monday);
  });

  test('nothing left to watch gives no finish date', () {
    final p = BingeCalculator.project(
      remainingEpisodes: 0,
      episodeRuntime: 30,
      minutesPerDay: 60,
      daysMask: 0x7F,
      startDate: monday,
      today: monday,
    );
    expect(p.isDone, isTrue);
    expect(p.finishDate, isNull);
  });
}

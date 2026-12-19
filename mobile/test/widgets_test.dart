import 'package:bingevault/core/theme/app_theme.dart';
import 'package:bingevault/views/widgets/episode_stepper.dart';
import 'package:bingevault/views/widgets/progress_ring.dart';
import 'package:bingevault/views/widgets/rating_bar.dart';
import 'package:bingevault/views/widgets/weekday_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget child) => MaterialApp(theme: AppTheme.light(), home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('RatingBar sets a value on tap and clears it on a second tap', (tester) async {
    int? value;
    await tester.pumpWidget(host(StatefulBuilder(
      builder: (context, setState) => RatingBar(value: value, size: 40, onChanged: (v) => setState(() => value = v)),
    )));
    final row = tester.getTopLeft(find.byType(RatingBar));
    await tester.tapAt(row + const Offset(40 * 3 - 10, 20)); // third star
    await tester.pump();
    expect(value, 3);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));

    await tester.tapAt(row + const Offset(40 * 3 - 10, 20));
    await tester.pump();
    expect(value, isNull);
  });

  testWidgets('ProgressRing shows the percentage label', (tester) async {
    await tester.pumpWidget(host(const ProgressRing(progress: 0.42, size: 80)));
    await tester.pumpAndSettle();
    expect(find.text('42%'), findsOneWidget);
  });

  testWidgets('WeekdaySelector toggles bits and applies presets', (tester) async {
    var mask = 0;
    await tester.pumpWidget(host(SizedBox(
      width: 360,
      child: StatefulBuilder(builder: (context, setState) => WeekdaySelector(mask: mask, onChanged: (m) => setState(() => mask = m))),
    )));
    await tester.tap(find.text('M'));
    await tester.pump();
    expect(mask, 1); // Monday bit
    await tester.tap(find.text('Weekends'));
    await tester.pump();
    expect(mask, 0x60);
  });

  testWidgets('EpisodeStepper disables minus at zero and increments', (tester) async {
    var value = 0;
    await tester.pumpWidget(host(StatefulBuilder(
      builder: (context, setState) => EpisodeStepper(value: value, max: 2, onChanged: (v) => setState(() => value = v)),
    )));
    await tester.tap(find.byTooltip('One episode less'));
    await tester.pump();
    expect(value, 0);
    await tester.tap(find.byTooltip('Watched one more episode'));
    await tester.pumpAndSettle();
    expect(value, 1);
    expect(find.text('1'), findsOneWidget);
  });
}

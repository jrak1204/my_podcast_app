import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/sleep_button.dart';
import 'package:podcast_app/sleep_timer.dart';

void main() {
  late DateTime clock;
  late int pauses;
  late SleepTimer timer;

  setUp(() {
    clock = DateTime(2026, 1, 1, 22);
    pauses = 0;
    timer = SleepTimer(now: () => clock)..onTimeUp = () => pauses++;
  });

  tearDown(() => timer.dispose());

  /// Moves the clock and lets the timer see it.
  Future<void> pass(WidgetTester tester, Duration time) async {
    clock = clock.add(time);
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('pauses once when time is up, then is off', (tester) async {
    timer.start(SleepOption.minutes15);
    await pass(tester, const Duration(minutes: 14, seconds: 59));
    expect(pauses, 0);
    await pass(tester, const Duration(seconds: 1));
    expect(pauses, 1);
    expect(timer.option, isNull);
    await pass(tester, const Duration(minutes: 30));
    expect(pauses, 1);
  });

  testWidgets('another option replaces the running one', (tester) async {
    timer.start(SleepOption.minutes5);
    await pass(tester, const Duration(minutes: 4));
    timer.start(SleepOption.minutes30);
    await pass(tester, const Duration(minutes: 29));
    expect(pauses, 0);
    await pass(tester, const Duration(minutes: 1));
    expect(pauses, 1);

    timer.start(SleepOption.minutes5);
    timer.start(SleepOption.endOfEpisode);
    await pass(tester, const Duration(hours: 1));
    expect(pauses, 1);
    expect(timer.option, SleepOption.endOfEpisode);
  });

  testWidgets('turned off, it never pauses', (tester) async {
    timer.start(SleepOption.minutes5);
    timer.turnOff();
    await pass(tester, const Duration(hours: 1));
    expect(pauses, 0);
  });

  test('time that ran out while paused does not stop a new start', () {
    timer.start(SleepOption.minutes5);
    clock = clock.add(const Duration(minutes: 4));
    timer.playbackStarted();
    expect(timer.option, SleepOption.minutes5);
    clock = clock.add(const Duration(minutes: 2));
    timer.playbackStarted();
    expect(timer.option, isNull);
    expect(pauses, 0);
  });

  test('"End of episode" stops at one episode end, minutes do not', () {
    timer.start(SleepOption.minutes5);
    expect(timer.episodeEnded(), isFalse);
    expect(timer.option, SleepOption.minutes5);
    timer.start(SleepOption.endOfEpisode);
    expect(timer.episodeEnded(), isTrue);
    expect(timer.episodeEnded(), isFalse);
  });

  testWidgets('the button shows the time left and can turn it off', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SleepButton(timer: timer)),
      ),
    );
    await tester.tap(find.text('Sleep'));
    await tester.pumpAndSettle();
    expect(find.text('Turn off'), findsNothing);
    await tester.tap(find.text('15 minutes'));
    await tester.pumpAndSettle();
    expect(find.text('15 min'), findsOneWidget);
    await pass(tester, const Duration(minutes: 14, seconds: 15));
    expect(find.text('45 sec'), findsOneWidget);

    await tester.tap(find.text('45 sec'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    expect(find.text('Sleep'), findsOneWidget);
    expect(timer.option, isNull);
  });
}

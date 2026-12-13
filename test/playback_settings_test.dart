import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/playback_settings.dart';
import 'package:podcast_app/settings_screen.dart';

void main() {
  test('only accepts saved skip times you can pick', () {
    expect(PlaybackSettings.parseSkip('45'), const Duration(seconds: 45));
    for (final bad in [null, '', 'abc', '0', '-5', '7']) {
      expect(PlaybackSettings.parseSkip(bad), isNull, reason: '"$bad"');
    }
  });

  testWidgets('picking a skip time shows and applies it', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    expect(find.text('15 seconds'), findsOneWidget);
    expect(find.text('30 seconds'), findsOneWidget);

    await tester.tap(find.text('Skip back'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.text('10 seconds'));
    await tester.pumpAndSettle();

    expect(PlaybackSettings.instance.skipBack, const Duration(seconds: 10));
    expect(PlaybackSettings.instance.skipForward, const Duration(seconds: 30));
    expect(find.text('10 seconds'), findsOneWidget);
    // There is no database on the PC, so saving fails and the screen says so.
    expect(find.text('Could not save that setting'), findsOneWidget);
  });
}

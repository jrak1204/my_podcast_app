import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/ad_checker.dart';
import 'package:podcast_app/groq.dart';
import 'package:podcast_app/groq_key.dart';
import 'package:podcast_app/groq_key_dialog.dart';
import 'package:podcast_app/player_screen.dart';
import 'package:podcast_app/shows_store.dart';
import 'package:podcast_app/skip_ads_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final stored = <String, String>{};

  setUp(() {
    stored.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async {
            final args = call.arguments as Map;
            final key = args['key'] as String?;
            switch (call.method) {
              case 'write':
                stored[key!] = args['value'] as String;
              case 'read':
                return stored[key];
              case 'delete':
                stored.remove(key);
            }
            return null;
          },
        );
  });
  tearDown(() => GroqKey.instance.remove());

  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );

  const shows = [Show(feedUrl: 'f', title: 'My show')];

  testWidgets('says where the audio goes, and asks for a key first', (
    tester,
  ) async {
    await show(tester, const SkipAdsSettings(shows: shows));
    expect(find.textContaining('sent to Groq'), findsOneWidget);
    expect(find.text('Needed to find ads'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Add a Groq key first'), findsOneWidget);
    await tester.tap(find.text('Add key'));
    await tester.pumpAndSettle();
    expect(find.byType(GroqKeyDialog), findsOneWidget);
  });

  testWidgets('a key is hidden, tested, saved, and removed', (tester) async {
    final tested = <String>[];
    Object? error;
    await show(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => GroqKeyDialog(
              test: (key) async {
                tested.add(key);
                if (error != null) throw error;
                return [];
              },
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).obscureText, true);
    await tester.enterText(find.byType(TextField), ' test-key ');
    await tester.pump();
    await tester.tap(find.text('Test key'));
    await tester.pumpAndSettle();
    expect(tested, ['test-key']);
    expect(find.text('This key works'), findsOneWidget);
    expect(stored, isEmpty);

    error = const GroqKeyRefused();
    await tester.tap(find.text('Test key'));
    await tester.pumpAndSettle();
    expect(find.text('Groq refused this key'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(stored.values, ['test-key']);
    expect(GroqKey.instance.isSet, isTrue);

    await show(tester, const SkipAdsSettings(shows: shows));
    expect(find.text('Saved'), findsOneWidget);
    expect(find.textContaining('test-key'), findsNothing);
    await GroqKey.instance.remove();
    expect(stored, isEmpty);
  });

  test('says why checking stands still', () {
    expect(pauseText(AdCheckPause.none, null), isNull);
    expect(pauseText(AdCheckPause.noWifi, null), contains('Wi-Fi'));
    expect(
      pauseText(AdCheckPause.groqLimit, DateTime(2026, 1, 1, 9, 5)),
      endsWith('at 9:05'),
    );
  });

  testWidgets('the seek bar draws the ads', (tester) async {
    const color = Color(0xFF123456);
    await show(
      tester,
      SliderTheme(
        data: const SliderThemeData(
          trackShape: AdTrackShape([
            (from: 0.0, to: 0.1),
            (from: 0.5, to: 0.501),
          ], color),
        ),
        child: Slider(value: 0.3, onChanged: (_) {}),
      ),
    );
    expect(
      find.byType(Slider),
      paints
        ..rect(color: color)
        ..rect(color: color),
    );
  });
}

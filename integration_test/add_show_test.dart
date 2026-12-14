// Runs on the emulator (real SQLite), not on the PC:
//   flutter test integration_test/add_show_test.dart -d emulator-5554
// Note: this reinstalls the app, which wipes its data.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:podcast_app/episodes_screen.dart';
import 'package:podcast_app/shows_store.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const url = 'https://example.test/add-show';
  const addLabel = 'Add to your podcasts';

  tearDown(() => ShowsStore.delete(url));

  Future<void> openEpisodes(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EpisodesScreen(
          podcast: Podcast(url: url, title: 'Test show', episodes: const []),
          feedUrl: url,
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
  }

  // The database answers outside the test's control, so wait for the screen
  // to catch up (at most 5 seconds).
  Future<void> pumpUntilGone(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 50 && finder.evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 50 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('looking at a show does not add it; the button does', (
    tester,
  ) async {
    await openEpisodes(tester);
    expect(await ShowsStore.find(url), isNull);

    await pumpUntilFound(tester, find.text(addLabel));
    await tester.tap(find.text(addLabel));
    await pumpUntilGone(tester, find.text(addLabel));
    expect((await ShowsStore.find(url))?.title, 'Test show');
    expect(find.text(addLabel), findsNothing);
    expect(find.text('Added to your podcasts'), findsOneWidget);
  });

  testWidgets('no button for a show you already have', (tester) async {
    await ShowsStore.save(const Show(feedUrl: url, title: 'Test show'));
    await openEpisodes(tester);
    expect(find.text(addLabel), findsNothing);
  });
}

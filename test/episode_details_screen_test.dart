import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/episode_details_screen.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  Episode episode({String description = '', int? number}) => Episode(
    guid: 'one',
    title: 'Neon Moss',
    description: description,
    length: 0,
    episode: number,
    contentUrl: 'https://example.test/one.mp3',
  );

  Future<void> open(
    WidgetTester tester,
    Episode episode,
    Future<Podcast> Function(String feedUrl) load,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EpisodeDetailsScreen(
          podcast: Podcast(title: 'My Show'),
          feedUrl: 'feed',
          episode: episode,
          load: load,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a description at hand is shown without loading the feed', (
    tester,
  ) async {
    await open(
      tester,
      episode(description: '<p>About <b>moss</b></p>'),
      (_) => fail('should not load'),
    );
    expect(
      find.textContaining('About moss', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a missing one comes from the feed, with the label', (
    tester,
  ) async {
    await open(
      tester,
      episode(),
      (_) async => Podcast(
        title: 'My Show',
        episodes: [episode(description: 'From the feed', number: 4)],
      ),
    );
    expect(find.text('E4: Neon Moss'), findsOneWidget);
    expect(
      find.textContaining('From the feed', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('says so when the feed has none', (tester) async {
    await open(tester, episode(), (_) async => Podcast(episodes: [episode()]));
    expect(find.text('No description'), findsOneWidget);
  });
}

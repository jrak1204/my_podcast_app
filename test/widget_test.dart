import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/add_podcast_screen.dart';
import 'package:podcast_app/main.dart';
import 'package:podcast_app/podcast_directory.dart';

void main() {
  testWidgets('Home opens the Add podcast screen from +', (tester) async {
    await tester.pumpWidget(const PodcastApp());
    expect(find.text('Podcasts'), findsOneWidget);
    expect(find.textContaining('No podcasts yet'), findsOneWidget);
    await tester.tap(find.byTooltip('Add podcast'));
    await tester.pumpAndSettle();
    expect(find.text('Podcast name or feed address'), findsOneWidget);
  });

  group('Add podcast search', () {
    Future<void> searchWith(
      WidgetTester tester,
      Future<List<FoundShow>> Function(String name) search,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: AddPodcastScreen(search: search)),
      );
      await tester.enterText(find.byType(TextField), ' radiolab ');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    testWidgets('lists results with their publisher', (tester) async {
      String? searchedFor;
      await searchWith(tester, (name) async {
        searchedFor = name;
        return const [
          FoundShow(
            feedUrl: 'https://example.test/a',
            title: 'Radiolab',
            publisher: 'WNYC Studios',
          ),
        ];
      });
      expect(searchedFor, 'radiolab');
      expect(find.text('Radiolab'), findsOneWidget);
      expect(find.text('WNYC Studios'), findsOneWidget);
    });

    testWidgets('says when nothing is found', (tester) async {
      await searchWith(tester, (_) async => []);
      expect(find.text('No podcasts found'), findsOneWidget);
    });

    testWidgets('says why a search failed', (tester) async {
      await searchWith(
        tester,
        (_) async =>
            throw const DirectorySearchException('No internet connection'),
      );
      expect(find.text('No internet connection'), findsOneWidget);
    });
  });
}

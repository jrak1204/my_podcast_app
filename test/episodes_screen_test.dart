import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/app_database.dart';
import 'package:podcast_app/episodes_screen.dart';
import 'package:podcast_search/podcast_search.dart';
import 'package:sqflite/sqflite.dart';

/// Answers the database plugin's calls as an empty, up-to-date database, so
/// the show isn't one of yours.
Object? _emptyDatabase(MethodCall call) {
  final sql = call.arguments is Map ? '${call.arguments['sql']}' : '';
  return switch (call.method) {
    'getDatabasesPath' => '.',
    'openDatabase' => {'id': 1},
    'query' when sql.toLowerCase().contains('user_version') => {
      'columns': ['user_version'],
      'rows': [
        [AppDatabase.version],
      ],
    },
    'query' => {'columns': <String>[], 'rows': <List<Object?>>[]},
    _ => null,
  };
}

void main() {
  setUp(() {
    databaseFactory = databaseFactorySqflitePlugin;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.tekartik.sqflite'),
          (call) async => _emptyDatabase(call),
        );
  });

  Future<void> openShow(WidgetTester tester) async {
    final show = Podcast(
      title: 'My Show',
      episodes: [
        for (final title in ['Neon Moss', 'Dollitics'])
          Episode(
            guid: title,
            title: title,
            description: '<p>About <b>$title</b></p>',
            length: 0,
            contentUrl: 'https://example.test/$title.mp3',
          ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EpisodesScreen(podcast: show, feedUrl: 'feed'),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('searches every episode, whatever chip is on', (tester) async {
    await openShow(tester);
    await tester.tap(find.text('Downloaded'));
    await tester.pumpAndSettle();
    expect(find.text('No episodes match these filters'), findsOneWidget);

    await tester.tap(find.byTooltip('Search episodes'));
    await tester.pumpAndSettle();
    expect(find.byType(FilterChip), findsNothing);
    await tester.enterText(find.byType(TextField), 'moss');
    await tester.pumpAndSettle();
    expect(find.text('Neon Moss'), findsOneWidget);
    expect(find.text('Dollitics'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz ');
    await tester.pumpAndSettle();
    expect(find.text('No episodes match "zzz"'), findsOneWidget);

    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    final chip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Downloaded'),
    );
    expect(chip.selected, isTrue);
  });

  testWidgets('back closes the search, then leaves the show', (tester) async {
    await openShow(tester);
    await tester.tap(find.byTooltip('Search episodes'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'moss');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Dollitics'), findsOneWidget);

    // A new search starts empty.
    await tester.tap(find.byTooltip('Search episodes'));
    await tester.pumpAndSettle();
    expect(find.text('Dollitics'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('Details in the long-press menu opens the description', (
    tester,
  ) async {
    await openShow(tester);
    await tester.longPress(find.text('Neon Moss'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('My Show'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Add to queue'), findsOneWidget);
    expect(find.byTooltip('Download'), findsOneWidget);
    expect(
      find.textContaining('About Neon Moss', findRichText: true),
      findsOneWidget,
    );
  });
}

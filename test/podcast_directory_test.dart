import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/podcast_directory.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  test('tells a feed address from a name', () {
    expect(isFeedAddress('https://example.test/feed.xml'), isTrue);
    expect(isFeedAddress(' HTTP://example.test/feed.xml'), isTrue);
    expect(isFeedAddress('radiolab'), isFalse);
    expect(isFeedAddress('http is fun'), isFalse);
  });

  test('leaves out results without a feed address', () {
    expect(FoundShow.fromItem(Item(collectionName: 'No feed')), isNull);
    final found = FoundShow.fromItem(
      Item(
        feedUrl: 'https://example.test/a',
        collectionName: 'A',
        artistName: 'Publisher',
      ),
    );
    expect(found?.title, 'A');
    expect(found?.publisher, 'Publisher');
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/up_next.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  QueuedEpisode item(String id) => QueuedEpisode(
    episodeId: id,
    feedUrl: 'https://example.test/feed',
    showTitle: 'Show',
    episodeTitle: id,
    guid: id,
    audioUrl: 'https://example.test/$id.mp3',
  );

  List<String> ids(List<QueuedEpisode> queue) =>
      queue.map((q) => q.episodeId).toList();

  final queue = [item('a'), item('b'), item('c')];

  test('"Play next" goes to the front, "Add to queue" to the end', () {
    expect(ids(placedIn(queue, item('d'), QueuePlace.next)), [
      'd',
      'a',
      'b',
      'c',
    ]);
    expect(ids(placedIn(queue, item('d'), QueuePlace.last)), [
      'a',
      'b',
      'c',
      'd',
    ]);
  });

  test('an episode already queued moves instead of appearing twice', () {
    expect(ids(placedIn(queue, item('c'), QueuePlace.next)), ['c', 'a', 'b']);
    expect(ids(placedIn(queue, item('a'), QueuePlace.last)), ['b', 'c', 'a']);
  });

  test('an episode without audio cannot be queued', () {
    final podcast = Podcast(url: 'u', title: 'Show');
    Episode episode(String? audio) => Episode(
      guid: 'g',
      title: 't',
      description: '',
      length: 0,
      contentUrl: audio,
    );
    expect(
      QueuedEpisode.from(feedUrl: 'u', podcast: podcast, episode: episode('')),
      isNull,
    );
    final queued = QueuedEpisode.from(
      feedUrl: 'u',
      podcast: podcast,
      episode: episode('https://example.test/a.mp3'),
    );
    expect(queued?.episodeId, 'u|g');
    expect(queued?.episode.contentUrl, 'https://example.test/a.mp3');
  });

  test('dragging moves an episode up or down the queue', () {
    final q = [item('a'), item('b'), item('c'), item('d')];
    expect(ids(movedIn(q, 0, 2)), ['b', 'c', 'a', 'd']);
    expect(ids(movedIn(q, 0, 3)), ['b', 'c', 'd', 'a']);
    expect(ids(movedIn(q, 3, 0)), ['d', 'a', 'b', 'c']);
    expect(ids(movedIn(q, 2, 1)), ['a', 'c', 'b', 'd']);
  });
}

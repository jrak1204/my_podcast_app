import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/episode_filter.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  Episode episode(String guid, {int? season}) => Episode(
    guid: guid,
    title: guid,
    description: '',
    length: 0,
    season: season,
  );

  // new: untouched; half: started; done: played; dl: downloaded, unplayed;
  // dldone: downloaded and played.
  final list = [
    episode('new', season: 1),
    episode('half', season: 1),
    episode('done', season: 2),
    episode('dl', season: 2),
    episode('dldone'),
  ];
  const states = {
    'new': EpisodeState(played: false, started: false, downloaded: false),
    'half': EpisodeState(played: false, started: true, downloaded: false),
    'done': EpisodeState(played: true, started: false, downloaded: false),
    'dl': EpisodeState(played: false, started: false, downloaded: true),
    'dldone': EpisodeState(played: true, started: false, downloaded: true),
  };

  List<String> shown(Set<EpisodeFilter> filters, {int? season}) =>
      filterEpisodes(
        list,
        filters: filters,
        season: season,
        stateOf: (e) => states[e.guid]!,
      ).map((e) => e.guid).toList();

  test('no filters shows everything, in list order', () {
    expect(shown({}), ['new', 'half', 'done', 'dl', 'dldone']);
  });

  test('each filter on its own', () {
    expect(shown({EpisodeFilter.unplayed}), ['new', 'half', 'dl']);
    expect(shown({EpisodeFilter.inProgress}), ['half']);
    expect(shown({EpisodeFilter.downloaded}), ['dl', 'dldone']);
  });

  test('combined filters must all match', () {
    expect(shown({EpisodeFilter.unplayed, EpisodeFilter.downloaded}), ['dl']);
    expect(
      shown({EpisodeFilter.inProgress, EpisodeFilter.downloaded}),
      isEmpty,
    );
  });

  test('a season shows only its episodes; no season shows all', () {
    expect(shown({}, season: 2), ['done', 'dl']);
    expect(shown({EpisodeFilter.unplayed}, season: 1), ['new', 'half']);
  });

  test('filters save and read back, ignoring unknown names', () {
    final saved = EpisodeFilter.saveAll({
      EpisodeFilter.downloaded,
      EpisodeFilter.unplayed,
    });
    expect(saved, 'unplayed,downloaded');
    expect(EpisodeFilter.parseAll(saved), {
      EpisodeFilter.unplayed,
      EpisodeFilter.downloaded,
    });
    expect(EpisodeFilter.parseAll('bogus,in_progress'), {
      EpisodeFilter.inProgress,
    });
    expect(EpisodeFilter.parseAll(''), isEmpty);
    expect(EpisodeFilter.parseAll(null), isEmpty);
  });

  test('seasons are listed lowest first, once each', () {
    expect(seasonsOf(list), [1, 2]);
  });
}

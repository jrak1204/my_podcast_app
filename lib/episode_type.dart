import 'package:podcast_search/podcast_search.dart';
import 'package:xml/xml.dart';

/// Extras a feed can mark. Ordinary episodes have no type here.
enum EpisodeType {
  trailer('Trailer'),
  bonus('Bonus');

  const EpisodeType(this.label);

  final String label;
}

/// The types read so far, kept next to the episodes they belong to because
/// podcast_search's Episode has no place for them.
final _types = Expando<EpisodeType>('episode type');

/// Whether the feed marks [episode] as a trailer or bonus. Null for ordinary
/// episodes, and for lists that don't come from a feed (offline).
EpisodeType? episodeTypeOf(Episode episode) => _types[episode];

void setEpisodeType(Episode episode, EpisodeType? type) =>
    _types[episode] = type;

/// The type of every item in a feed, in feed order.
List<EpisodeType?> readEpisodeTypes(String feedXml) {
  final channel = XmlDocument.parse(feedXml).findAllElements('channel').first;
  return [
    for (final item in channel.findElements('item'))
      switch (item
          .getElement('itunes:episodeType')
          ?.innerText
          .trim()
          .toLowerCase()) {
        'trailer' => EpisodeType.trailer,
        'bonus' => EpisodeType.bonus,
        _ => null,
      },
  ];
}

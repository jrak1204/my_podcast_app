import 'package:podcast_search/podcast_search.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Oct 15, 2019", in the phone's time zone.
String formatDate(DateTime date) {
  final local = date.toLocal();
  return '${_months[local.month - 1]} ${local.day}, ${local.year}';
}

/// "47 min", rounded up like "min left" is. Null when the length isn't known.
String? formatLength(Duration? length) {
  if (length == null || length <= Duration.zero) return null;
  return '${(length.inSeconds / 60).ceil()} min';
}

/// When an episode came out and how long it is: ["Oct 15, 2019", "47 min"].
/// What isn't known is left out.
///
/// [realLength] is the audio's own length, known once it has been played. It
/// beats the feed's, which often misses the ads.
List<String> episodeFacts(Episode episode, {Duration? realLength}) => [
  if (episode.publicationDate case final date?) formatDate(date),
  ?(formatLength(realLength) ?? formatLength(episode.duration)),
];

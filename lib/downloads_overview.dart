import 'downloads_store.dart';
import 'shows_store.dart';

/// "480 MB" or "2.5 GB", counting 1000s like Android's storage settings.
String formatSize(int bytes) {
  const mb = 1000 * 1000;
  const gb = 1000 * mb;
  if (bytes >= gb) {
    final tenths = (bytes / gb * 10).round();
    return tenths % 10 == 0 ? '${tenths ~/ 10} GB' : '${tenths / 10} GB';
  }
  if (bytes >= mb) return '${(bytes / mb).round()} MB';
  if (bytes > 0) return '1 MB';
  return '0 MB';
}

/// "1 episode" or "12 episodes".
String episodeCount(int count) => count == 1 ? '1 episode' : '$count episodes';

/// One show's finished downloads, as a heading on the Downloads screen.
class ShowDownloads {
  const ShowDownloads({
    required this.feedUrl,
    required this.title,
    required this.show,
    required this.records,
    required this.bytes,
  });

  final String feedUrl;
  final String title;

  /// Null for downloads whose show is no longer in your shows.
  final Show? show;

  /// In the show's own sort (by release date).
  final List<DownloadRecord> records;
  final int bytes;
}

/// Everything the Downloads screen lists.
class DownloadsOverview {
  const DownloadsOverview(this.shows);

  final List<ShowDownloads> shows;

  int get count => shows.fold(0, (sum, s) => sum + s.records.length);
  int get bytes => shows.fold(0, (sum, s) => sum + s.bytes);
  bool get isEmpty => shows.isEmpty;
}

/// Groups finished downloads by show, in the order of [shows] (A to Z, like
/// Home). Each show's downloads follow its sort; ones without a release date
/// go last. Downloads of a show that's gone come after, under their own
/// title. [sizeOf] gives each download's file size in bytes.
DownloadsOverview groupDownloads({
  required List<Show> shows,
  required Iterable<DownloadRecord> records,
  required int Function(DownloadRecord record) sizeOf,
}) {
  final byFeed = <String, List<DownloadRecord>>{};
  for (final r in records) {
    if (r.status != DownloadStatus.downloaded) continue;
    byFeed.putIfAbsent(r.feedUrl, () => []).add(r);
  }
  ShowDownloads group(String feedUrl, String title, Show? show) {
    final list = _inOrder(
      byFeed.remove(feedUrl)!,
      show?.listSort ?? ReleaseOrder.oldestFirst,
    );
    return ShowDownloads(
      feedUrl: feedUrl,
      title: title,
      show: show,
      records: list,
      bytes: list.fold(0, (sum, r) => sum + sizeOf(r)),
    );
  }

  return DownloadsOverview([
    for (final show in shows)
      if (byFeed.containsKey(show.feedUrl))
        group(show.feedUrl, show.title, show),
    for (final feedUrl in byFeed.keys.toList())
      group(feedUrl, byFeed[feedUrl]!.first.showTitle, null),
  ]);
}

List<DownloadRecord> _inOrder(List<DownloadRecord> list, ReleaseOrder order) {
  final dated = list.where((r) => r.publishedAt != null).toList();
  final undated = list.where((r) => r.publishedAt == null);
  final place = {for (final (i, r) in dated.indexed) r.episodeId: i};
  dated.sort((a, b) {
    final byDate = a.publishedAt!.compareTo(b.publishedAt!);
    final ordered = order == ReleaseOrder.oldestFirst ? byDate : -byDate;
    return ordered != 0
        ? ordered
        : place[a.episodeId]!.compareTo(place[b.episodeId]!);
  });
  return [...dated, ...undated];
}

/// The finished downloads in [overview] whose episodes are played.
List<DownloadRecord> playedDownloads(
  DownloadsOverview overview,
  bool Function(String episodeId) isPlayed,
) => [
  for (final show in overview.shows)
    for (final r in show.records)
      if (isPlayed(r.episodeId)) r,
];

/// "12 played downloads (640 MB)", for the question before deleting them.
String downloadsSummary(int count, int bytes, {String kind = ''}) {
  final noun = count == 1 ? 'download' : 'downloads';
  final words = kind.isEmpty ? noun : '$kind $noun';
  return '$count $words (${formatSize(bytes)})';
}

/// Downloads that haven't finished: running ones first, then failed ones,
/// each group by show title and then episode title.
List<DownloadRecord> unfinishedDownloads(Iterable<DownloadRecord> records) {
  int rank(DownloadRecord r) => r.status == DownloadStatus.downloading ? 0 : 1;
  final list = records
      .where((r) => r.status != DownloadStatus.downloaded)
      .toList();
  list.sort((a, b) {
    final byStatus = rank(a).compareTo(rank(b));
    if (byStatus != 0) return byStatus;
    final byShow = a.showTitle.toLowerCase().compareTo(
      b.showTitle.toLowerCase(),
    );
    if (byShow != 0) return byShow;
    return a.episodeTitle.toLowerCase().compareTo(b.episodeTitle.toLowerCase());
  });
  return list;
}

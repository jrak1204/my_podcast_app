import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/downloads_overview.dart';
import 'package:podcast_app/downloads_store.dart';
import 'package:podcast_app/shows_store.dart';

DownloadRecord rec(
  String feed,
  String guid, {
  int? day,
  DownloadStatus status = DownloadStatus.downloaded,
  String show = 'Show',
}) => DownloadRecord(
  episodeId: '$feed|$guid',
  feedUrl: feed,
  showTitle: show,
  episodeTitle: guid,
  audioUrl: 'https://x/$guid.mp3',
  fileName: '$guid.mp3',
  status: status,
  publishedAt: day == null ? null : DateTime(2026, 1, day),
);

void main() {
  test('sizes read like Android storage', () {
    expect(formatSize(0), '0 MB');
    expect(formatSize(400 * 1000), '1 MB');
    expect(formatSize(480 * 1000 * 1000), '480 MB');
    expect(formatSize(2500 * 1000 * 1000), '2.5 GB');
    expect(formatSize(2000 * 1000 * 1000), '2 GB');
    expect(episodeCount(1), '1 episode');
    expect(episodeCount(12), '12 episodes');
  });

  test('groups finished downloads by show, in Home order, with totals', () {
    const a = Show(feedUrl: 'a', title: 'Alpha');
    const b = Show(feedUrl: 'b', title: 'Beta');
    const c = Show(feedUrl: 'c', title: 'Gamma');
    final overview = groupDownloads(
      shows: [a, b, c],
      records: [
        rec('b', 'b1', day: 1),
        rec('a', 'a1', day: 2),
        rec('a', 'a2', day: 3, status: DownloadStatus.downloading),
        rec('a', 'a3', day: 4, status: DownloadStatus.failed),
        rec('gone', 'g1', show: 'Old show'),
      ],
      sizeOf: (r) => 100,
    );
    expect(overview.shows.map((s) => s.title), ['Alpha', 'Beta', 'Old show']);
    expect(overview.shows.first.records.map((r) => r.episodeTitle), ['a1']);
    expect(overview.shows.last.show, isNull);
    expect(overview.count, 3);
    expect(overview.bytes, 300);
    expect(overview.shows.first.bytes, 100);
  });

  test("each show's downloads follow its sort, undated last", () {
    const oldest = Show(feedUrl: 'a', title: 'A');
    const newest = Show(
      feedUrl: 'b',
      title: 'B',
      listSort: ReleaseOrder.newestFirst,
    );
    final overview = groupDownloads(
      shows: [oldest, newest],
      records: [
        rec('a', 'x'),
        rec('a', 'a2', day: 2),
        rec('a', 'a1', day: 1),
        rec('b', 'b1', day: 1),
        rec('b', 'y'),
        rec('b', 'b2', day: 2),
      ],
      sizeOf: (r) => 1,
    );
    expect(overview.shows[0].records.map((r) => r.episodeTitle), [
      'a1',
      'a2',
      'x',
    ]);
    expect(overview.shows[1].records.map((r) => r.episodeTitle), [
      'b2',
      'b1',
      'y',
    ]);
  });

  test('nothing downloaded is empty', () {
    final overview = groupDownloads(
      shows: const [Show(feedUrl: 'a', title: 'A')],
      records: [rec('a', 'a1', status: DownloadStatus.failed)],
      sizeOf: (r) => 1,
    );
    expect(overview.isEmpty, isTrue);
    expect(overview.count, 0);
  });

  test("played downloads and the delete question", () {
    const a = Show(feedUrl: "a", title: "A");
    final overview = groupDownloads(
      shows: [a],
      records: [rec("a", "a1", day: 1), rec("a", "a2", day: 2)],
      sizeOf: (r) => 320 * 1000 * 1000,
    );
    final played = playedDownloads(overview, (id) => id == "a|a2");
    expect(played.map((r) => r.episodeTitle), ["a2"]);
    expect(
      downloadsSummary(12, 640 * 1000 * 1000, kind: "played"),
      "12 played downloads (640 MB)",
    );
    expect(downloadsSummary(1, 2 * 1000 * 1000), "1 download (2 MB)");
  });

  test("unfinished downloads: running first, then failed", () {
    final list = unfinishedDownloads([
      rec("b", "b1", show: "Beta", status: DownloadStatus.failed),
      rec("a", "a1", show: "Alpha"),
      rec("a", "a2", show: "Alpha", status: DownloadStatus.downloading),
      rec("a", "a0", show: "Alpha", status: DownloadStatus.failed),
      rec("b", "b2", show: "Beta", status: DownloadStatus.downloading),
    ]);
    expect(list.map((r) => r.episodeTitle), ["a2", "b2", "a0", "b1"]);
  });
}

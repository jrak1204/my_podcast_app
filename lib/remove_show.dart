import 'download_manager.dart';
import 'ignored_episodes.dart';
import 'player_service.dart';
import 'shows_store.dart';
import 'up_next.dart';

/// Removes a show, its downloads and its episodes in the queue. Where you stopped in its episodes is
/// kept, so adding the show again picks up where you were.
///
/// The show itself goes last: if something fails before that, it is still on
/// Home and you can try again.
Future<void> removeShow(String feedUrl) async {
  await PlayerService.instance.stopIfFromFeed(feedUrl);
  await UpNext.instance.removeShow(feedUrl);
  await DownloadManager.instance.deleteForFeed(feedUrl);
  await IgnoredEpisodes.instance.removeShow(feedUrl);
  await ShowsStore.delete(feedUrl);
}

/// What the confirmation says, for a show with this many downloads.
String removeShowMessage(int downloads) {
  const kept = 'If you add it again, you can carry on where you stopped.';
  return switch (downloads) {
    0 => kept,
    1 => 'Its 1 download will be deleted. $kept',
    _ => 'Its $downloads downloads will be deleted. $kept',
  };
}

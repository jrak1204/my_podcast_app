import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:podcast_search/podcast_search.dart';

import 'download_settings.dart';
import 'downloads_store.dart';
import 'episode_description.dart';
import 'shows_store.dart';

/// Starts, tracks and cancels episode downloads, and keeps the downloads
/// database in step with what the downloader reports.
///
/// One shared instance (`DownloadManager.instance`), like a Laravel service
/// bound as a singleton. Screens listen to it and rebuild when it changes.
class DownloadManager extends ChangeNotifier {
  DownloadManager._();
  static final instance = DownloadManager._();

  static const _folder = 'episodes';

  /// The group of downloads the app starts by itself (auto-download).
  static const _autoGroup = 'auto';

  /// Downloads database rows, keyed by episode ID.
  final Map<String, DownloadRecord> _records = {};

  /// Live progress (0.0 to 1.0) of running downloads, keyed by episode ID.
  final Map<String, double> _progress = {};

  StreamSubscription<TaskUpdate>? _updates;

  /// Called with a short message when a download fails, so the app can show
  /// it at the bottom of whatever screen is open. Set in main().
  void Function(String message)? onFailure;

  /// Called when a download has finished, and when a download's file is gone
  /// or about to be replaced. Set in main().
  void Function(String episodeId)? onDownloaded;
  void Function(String episodeId)? onFileGone;

  /// Call once in main(), before runApp.
  Future<void> init() async {
    // The listener must be registered before start(), so updates that
    // happened while the app was closed are not missed.
    _updates ??= FileDownloader().updates.listen(_onUpdate);
    // doRescheduleKilledTasks: false, because the spec says never retry
    // automatically; an interrupted download is handled as failed instead.
    await FileDownloader().start(
      autoCleanDatabase: true,
      doRescheduleKilledTasks: false,
    );
    for (final r in await DownloadsStore.all()) {
      _records[r.episodeId] = r;
    }
    await _settleInterruptedDownloads();
    await _forgetMissingFiles();
    notifyListeners();
  }

  /// Rows still marked "downloading" whose download is no longer running
  /// were interrupted (for example Android stopped the app). If the file
  /// made it, mark it downloaded; otherwise mark it failed and remove the
  /// partial file. Spec: an interrupted download shows as failed on next open.
  Future<void> _settleInterruptedDownloads() async {
    final stale = _records.values
        .where((r) => r.status == DownloadStatus.downloading)
        .toList();
    if (stale.isEmpty) return;
    final running = {
      for (final t in await FileDownloader().allTasks(allGroups: true))
        t.taskId,
    };
    for (final r in stale) {
      if (running.contains(_taskIdFor(r.episodeId))) continue;
      final file = await _fileFor(r);
      final finished = await file.exists();
      final status = finished
          ? DownloadStatus.downloaded
          : DownloadStatus.failed;
      await DownloadsStore.setStatus(r.episodeId, status);
      _records[r.episodeId] = (await DownloadsStore.find(r.episodeId))!;
    }
  }

  /// Android's backup brings back the list of downloads but not the files. On
  /// a new phone, downloads without their file are forgotten, so they show as
  /// not downloaded and auto-download can get them again.
  Future<void> _forgetMissingFiles() async {
    final downloaded = _records.values
        .where((r) => r.status == DownloadStatus.downloaded)
        .toList();
    for (final r in downloaded) {
      if (await (await _fileFor(r)).exists()) continue;
      debugPrint('Forgetting a download without its file: ${r.episodeTitle}');
      await DownloadsStore.delete(r.episodeId);
      _records.remove(r.episodeId);
    }
  }

  DownloadRecord? recordFor(String episodeId) => _records[episodeId];

  /// Progress of a running download, or null if it has not reported any yet.
  double? progressFor(String episodeId) => _progress[episodeId];

  static String episodeIdFor(String feedUrl, Episode episode) {
    return DownloadRecord.idFor(
      feedUrl: feedUrl,
      guid: episode.guid,
      audioUrl: episode.contentUrl ?? '',
    );
  }

  /// Start downloading an episode. Returns false if it could not be queued.
  /// [auto] is for downloads the app starts by itself: they wait for Wi-Fi
  /// (unless you allow mobile data) and fail without a message.
  Future<bool> start({
    required String feedUrl,
    required String showTitle,
    required Episode episode,
    bool auto = false,
  }) async {
    final audioUrl = episode.contentUrl;
    if (audioUrl == null || audioUrl.isEmpty) return false;

    final episodeId = episodeIdFor(feedUrl, episode);
    final taskId = _taskIdFor(episodeId);
    final fileName = '$taskId${_extensionFor(audioUrl)}';

    final record = DownloadRecord(
      episodeId: episodeId,
      feedUrl: feedUrl,
      showTitle: showTitle,
      episodeTitle: episode.title,
      audioUrl: audioUrl,
      fileName: fileName,
      status: DownloadStatus.downloading,
      publishedAt: episode.publicationDate,
      length: episode.duration,
      description: descriptionOf(episode),
    );
    await DownloadsStore.save(record);
    onFileGone?.call(episodeId);
    _records[episodeId] = record;
    _progress[episodeId] = 0;
    notifyListeners();

    final task = DownloadTask(
      taskId: taskId,
      url: audioUrl,
      filename: fileName,
      directory: _folder,
      baseDirectory: BaseDirectory.applicationDocuments,
      updates: Updates.statusAndProgress,
      // Lets Android continue past its ~9 minute limit for background work
      // (when the server supports resuming).
      allowPause: true,
      metaData: episodeId,
      group: auto ? _autoGroup : FileDownloader.defaultGroup,
      requiresWiFi: auto && !DownloadSettings.instance.mobileData,
    );
    final queued = await FileDownloader().enqueue(task);
    if (!queued) {
      await DownloadsStore.setStatus(episodeId, DownloadStatus.failed);
      _records[episodeId] = record.copyWith(status: DownloadStatus.failed);
      _progress.remove(episodeId);
      notifyListeners();
    }
    return queued;
  }

  /// Starts a failed download again, from what its row remembers. Started
  /// by hand, so it doesn't wait for Wi-Fi and reports a failure.
  Future<bool> retry(DownloadRecord record) => start(
    feedUrl: record.feedUrl,
    showTitle: record.showTitle,
    episode: episodeFromRecord(record),
  );

  /// The episode a download was made from, as far as its row remembers it.
  static Episode episodeFromRecord(DownloadRecord record) {
    final prefix = '${record.feedUrl}|';
    return Episode(
      // Recover the guid from the episode ID, so the ID works out the same
      // and the rows find their downloads.
      guid: record.episodeId.startsWith(prefix)
          ? record.episodeId.substring(prefix.length)
          : '',
      title: record.episodeTitle,
      description: record.description ?? '',
      length: 0,
      contentUrl: record.audioUrl,
      publicationDate: record.publishedAt,
      duration: record.length,
    );
  }

  /// Fills in what downloads made by older versions of the app don't have:
  /// release date (before 0.4), length and description (before 0.10).
  /// Called when a show's feed has loaded.
  Future<void> fillDetails(String feedUrl, List<Episode> episodes) async {
    try {
      for (final episode in episodes) {
        final id = episodeIdFor(feedUrl, episode);
        final record = _records[id];
        if (record == null) continue;
        final date = record.publishedAt == null
            ? episode.publicationDate
            : null;
        final length = record.length == null ? episode.duration : null;
        final description = record.description == null
            ? descriptionOf(episode)
            : null;
        if (date == null && length == null && description == null) continue;
        await DownloadsStore.setDetails(
          id,
          publishedAt: date,
          length: length,
          description: description,
        );
        final fresh = await DownloadsStore.find(id);
        if (fresh != null) _records[id] = fresh;
      }
    } catch (e) {
      debugPrint('Could not save episode details: $e');
    }
  }

  /// A show built only from its downloaded episodes, for when its feed
  /// can't load (offline). Null if the show has no downloads.
  Future<Podcast?> offlinePodcast(Show show) async {
    final feedUrl = show.feedUrl;
    final downloaded = (await DownloadsStore.forFeed(feedUrl))
        .where((r) => r.status == DownloadStatus.downloaded)
        .toList();
    if (downloaded.isEmpty) return null;
    return Podcast(
      url: feedUrl,
      title: show.title,
      image: show.artworkUrl,
      episodes: downloaded.map(episodeFromRecord).toList(),
    );
  }

  /// Full path of the saved file if this episode is downloaded and the file
  /// is really there, otherwise null (meaning: stream it instead).
  Future<String?> localFileFor(String episodeId) async {
    final record = _records[episodeId];
    if (record == null || record.status != DownloadStatus.downloaded) {
      return null;
    }
    final file = await _fileFor(record);
    return await file.exists() ? file.path : null;
  }

  /// Remove a downloaded episode: its file and its database record.
  Future<void> delete(String episodeId) async {
    final record = _records[episodeId];
    // Row first: if a download finishes right now, _onStatus finds no row and
    // deletes the file itself.
    await DownloadsStore.delete(episodeId);
    onFileGone?.call(episodeId);
    if (record != null) {
      try {
        final file = await _fileFor(record);
        if (await file.exists()) await file.delete();
      } catch (e) {
        debugPrint('Could not delete downloaded file: $e');
      }
    }
    _records.remove(episodeId);
    _progress.remove(episodeId);
    notifyListeners();
  }

  /// Every download, in any state.
  Iterable<DownloadRecord> get records => _records.values;

  /// Bytes taken by every finished download.
  Future<int> totalBytes() async {
    var total = 0;
    for (final r in _records.values.toList()) {
      if (r.status == DownloadStatus.downloaded) total += await sizeOf(r);
    }
    return total;
  }

  /// Size of a download's file in bytes; 0 if the file isn't there.
  Future<int> sizeOf(DownloadRecord record) async {
    try {
      final file = await _fileFor(record);
      return await file.exists() ? await file.length() : 0;
    } catch (e) {
      debugPrint('Could not read a download size: $e');
      return 0;
    }
  }

  /// Downloads of one show, in any state.
  List<DownloadRecord> recordsForFeed(String feedUrl) =>
      _records.values.where((r) => r.feedUrl == feedUrl).toList();

  /// Removes everything downloaded for one show: running downloads are
  /// cancelled, files and database rows are deleted.
  Future<void> deleteForFeed(String feedUrl) async {
    for (final record in recordsForFeed(feedUrl)) {
      // Deleting the row first means a download that finishes or fails in
      // the meantime cleans up its own file (see _onStatus).
      await delete(record.episodeId);
      if (record.status == DownloadStatus.downloading) {
        await cancel(record.episodeId);
      }
    }
  }

  static Future<File> _fileFor(DownloadRecord record) async {
    final docs = await getApplicationDocumentsDirectory();
    return File('${docs.path}/$_folder/${record.fileName}');
  }

  /// Cancel a running download. The status update that follows removes the
  /// record and any partial file.
  Future<void> cancel(String episodeId) async {
    await FileDownloader().cancelTaskWithId(_taskIdFor(episodeId));
  }

  Future<void> _onUpdate(TaskUpdate update) async {
    final episodeId = update.task.metaData;
    if (episodeId.isEmpty) return;

    switch (update) {
      case TaskProgressUpdate(:final progress):
        // Negative values are codes (failed, canceled...), not progress.
        if (progress >= 0 && progress <= 1 && _records.containsKey(episodeId)) {
          _progress[episodeId] = progress;
          notifyListeners();
        }
      case TaskStatusUpdate(:final status):
        await _onStatus(episodeId, update.task, status);
    }
  }

  Future<void> _onStatus(String episodeId, Task task, TaskStatus status) async {
    debugPrint('Download ${task.taskId}: $status');
    switch (status) {
      case TaskStatus.complete:
        await DownloadsStore.setStatus(episodeId, DownloadStatus.downloaded);
        _progress.remove(episodeId);
      case TaskStatus.failed:
      case TaskStatus.notFound:
        // The row shows the retry icon. Nothing retries automatically.
        await DownloadsStore.setStatus(episodeId, DownloadStatus.failed);
        await _deleteFile(task);
        _progress.remove(episodeId);
        // No row: it was removed while running, so there is nothing to retry.
        final title = (await DownloadsStore.find(episodeId))?.episodeTitle;
        if (title == null) return;
        // Auto-downloads fail quietly: the row shows retry, and the next
        // check tries again.
        if (task.group != _autoGroup) {
          onFailure?.call(
            status == TaskStatus.notFound
                ? "Couldn't download $title: the server says it doesn't exist."
                : "Couldn't download $title. Tap retry to try again.",
          );
        }
      case TaskStatus.canceled:
        await DownloadsStore.delete(episodeId);
        await _deleteFile(task);
        _progress.remove(episodeId);
      case TaskStatus.enqueued:
      case TaskStatus.running:
      case TaskStatus.waitingToRetry:
      case TaskStatus.paused:
        return;
    }
    final fresh = await DownloadsStore.find(episodeId);
    if (fresh == null) {
      // Cancelled, or removed while it was running: leave no file behind.
      await _deleteFile(task);
      _records.remove(episodeId);
    } else {
      _records[episodeId] = fresh;
      if (fresh.status == DownloadStatus.downloaded) {
        onDownloaded?.call(episodeId);
      }
    }
    notifyListeners();
  }

  Future<void> _deleteFile(Task task) async {
    try {
      final file = File(await task.filePath());
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('Could not delete partial file: $e');
    }
  }

  /// A short, file-name-safe ID that is always the same for the same episode
  /// (FNV-1a hash of the episode ID, written in hex).
  static String _taskIdFor(String episodeId) {
    var hash = 0xcbf29ce484222325;
    for (final unit in episodeId.codeUnits) {
      hash ^= unit;
      hash *= 0x100000001b3; // wraps at 64 bits, which FNV expects
    }
    return 'ep_${hash.toUnsigned(64).toRadixString(16)}';
  }

  /// The audio address's file extension (".mp3", ".m4a"...), or ".mp3".
  static String _extensionFor(String audioUrl) {
    final path = Uri.tryParse(audioUrl)?.path ?? '';
    final match = RegExp(r'\.([A-Za-z0-9]{2,4})$').firstMatch(path);
    return match == null ? '.mp3' : '.${match.group(1)!.toLowerCase()}';
  }
}

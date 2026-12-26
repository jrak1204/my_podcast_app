import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:podcast_search/podcast_search.dart';

import 'episode_type.dart';

const _timeout = Duration(seconds: 20);

/// Loads a show's feed. Use this instead of podcast_search's Feed.loadFeed,
/// which drops the episode types (trailer, bonus).
Future<Podcast> loadFeed(String url) async =>
    parseFeed(await _fetch(url), tempDir: await getTemporaryDirectory());

Future<String> _fetch(String url) async {
  final client = HttpClient()
    ..connectionTimeout = _timeout
    // Some hosts turn away requests that don't name an app.
    ..userAgent = 'podcast_app';
  try {
    final request = await client.getUrl(Uri.parse(url)).timeout(_timeout);
    final response = await request.close().timeout(_timeout);
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Status ${response.statusCode}', uri: Uri.parse(url));
    }
    // The timeout is for a feed that stops arriving, not for a slow one.
    return await response
        .timeout(_timeout)
        .transform(const Utf8Decoder(allowMalformed: true))
        .join();
  } finally {
    client.close(force: true);
  }
}

/// Turns a feed's text into a show with its episodes and their types.
///
/// podcast_search only reads text from a file, so it goes through a temporary
/// one in [tempDir].
Future<Podcast> parseFeed(String feedXml, {required Directory tempDir}) async {
  final Podcast podcast;
  // A folder of its own, because several feeds can load at once.
  final folder = await tempDir.createTemp('feed');
  try {
    final file = File('${folder.path}/feed.xml');
    await file.writeAsString(feedXml);
    podcast = await Feed.loadFeedFile(file: file.path);
  } finally {
    await folder.delete(recursive: true);
  }

  try {
    final types = readEpisodeTypes(feedXml);
    // podcast_search makes one episode per item, in the same order.
    if (types.length == podcast.episodes.length) {
      for (final (i, episode) in podcast.episodes.indexed) {
        setEpisodeType(episode, types[i]);
      }
    }
  } catch (e) {
    // The show still opens, without the labels.
    debugPrint('Could not read the episode types: $e');
  }
  return podcast;
}

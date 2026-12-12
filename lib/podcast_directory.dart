import 'package:flutter/foundation.dart';
import 'package:podcast_search/podcast_search.dart';

import 'network.dart';

/// A show found by searching. It is not one of your shows until you add it.
class FoundShow {
  const FoundShow({
    required this.feedUrl,
    required this.title,
    this.publisher,
    this.artworkUrl,
  });

  final String feedUrl;
  final String title;
  final String? publisher;
  final String? artworkUrl;

  /// Null when the result has no feed address, because the app can't open it.
  static FoundShow? fromItem(Item item) {
    final feedUrl = item.feedUrl?.trim() ?? '';
    if (feedUrl.isEmpty) return null;
    return FoundShow(
      feedUrl: feedUrl,
      title: item.collectionName ?? item.trackName ?? feedUrl,
      publisher: item.artistName,
      artworkUrl: item.artworkUrl600 ?? item.artworkUrl100,
    );
  }
}

/// A search that didn't work. [message] can be shown to the user.
class DirectorySearchException implements Exception {
  const DirectorySearchException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Whether [text] should be opened as a feed instead of searched for.
bool isFeedAddress(String text) {
  final lower = text.trim().toLowerCase();
  return lower.startsWith('http://') || lower.startsWith('https://');
}

/// Searches Apple's podcast directory by name.
///
/// Apple allows roughly 20 searches a minute, so call this when the user
/// presses search, not while they type.
Future<List<FoundShow>> searchDirectory(String name) async {
  SearchResult? result;
  try {
    result = await Search().search(
      name,
      limit: 25,
      // False would hide every show that is marked explicit.
      explicit: true,
    );
  } catch (e) {
    debugPrint('Podcast search failed: $e');
  }
  if (result == null || !result.successful) {
    debugPrint('Podcast search error: ${result?.lastError}');
    throw DirectorySearchException(
      await hasNetwork()
          ? 'Search failed, try again'
          : 'No internet connection',
    );
  }
  return [for (final item in result.items) ?FoundShow.fromItem(item)];
}

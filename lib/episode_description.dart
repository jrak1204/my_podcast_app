import 'package:podcast_search/podcast_search.dart';

/// What the feed says about an episode, usually as HTML. Feeds can carry two
/// texts; this is the longer one. Null if there is none.
String? descriptionOf(Episode episode) {
  final short = episode.description.trim();
  final full = episode.content?.trim() ?? '';
  final text = full.length > short.length ? full : short;
  return text.isEmpty ? null : text;
}

/// [text] ready to show as HTML. Plain text gets its line breaks marked,
/// because HTML would run the lines together.
///
/// Some feeds (Podcasting 2.0) escape their bold and italics once too often,
/// which would show as "<b>" on the page; those are turned back into tags.
String asHtml(String text) {
  final fixed = text.replaceAllMapped(
    RegExp(r'&lt;(/?(?:b|i|u|em|strong))&gt;', caseSensitive: false),
    (match) => '<${match[1]}>',
  );
  final hasTags = RegExp(r'</?[a-zA-Z][^>]*>').hasMatch(fixed);
  return hasTags ? fixed : fixed.replaceAll(RegExp(r'\r?\n'), '<br>');
}

/// The address a tapped link may open: web and mail only. Null for anything
/// else, because descriptions are written by others.
Uri? linkToOpen(String link) {
  final uri = Uri.tryParse(link.trim());
  return switch (uri?.scheme) {
    'http' || 'https' when uri!.host.isNotEmpty => uri,
    'mailto' => uri,
    _ => null,
  };
}

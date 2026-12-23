import 'package:podcast_search/podcast_search.dart';

import 'shows_store.dart';

/// [episodes] in release order: oldest or newest first. Episodes without a
/// release date go last, in list order; same-day episodes keep list order.
List<Episode> inReleaseOrder(Iterable<Episode> episodes, ReleaseOrder order) {
  final list = episodes.toList();
  final dated = list.where((e) => e.publicationDate != null).toList();
  final undated = list.where((e) => e.publicationDate == null);
  // List.sort isn't stable, so ties keep list order through their index.
  final place = {for (final (i, e) in dated.indexed) e: i};
  dated.sort((a, b) {
    final byDate = a.publicationDate!.compareTo(b.publicationDate!);
    final ordered = order == ReleaseOrder.oldestFirst ? byDate : -byDate;
    return ordered != 0 ? ordered : place[a]!.compareTo(place[b]!);
  });
  return [...dated, ...undated];
}

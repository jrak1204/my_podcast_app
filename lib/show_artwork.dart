import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// A show's square artwork. The image is kept on the phone after the first
/// load, so it also shows offline. A podcast icon stands in while it loads,
/// when there is no artwork, and when it can't be loaded.
class ShowArtwork extends StatelessWidget {
  const ShowArtwork({super.key, required this.url, required this.size});

  final String? url;

  /// Width and height.
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    final colors = Theme.of(context).colorScheme;
    final icon = ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.podcasts,
          size: size / 2,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
    // Feeds often have 3000 pixel artwork. Decoding it at the size shown
    // saves a lot of memory.
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).ceil();
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox.square(
        dimension: size,
        child: url == null || url.isEmpty
            ? icon
            : CachedNetworkImage(
                imageUrl: url,
                memCacheWidth: pixels,
                fit: BoxFit.cover,
                placeholder: (_, _) => icon,
                errorWidget: (_, _, _) => icon,
              ),
      ),
    );
  }
}

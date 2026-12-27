import 'ad_rules.dart';

/// Decides when to jump over an ad, apart from the player itself.
///
/// Jumping into an ad yourself (the seek bar, a skip button, the lock screen)
/// means you want to hear it: it then plays until the episode is loaded again.
class AdSkipper {
  /// The ads in the loaded episode. They can arrive while it's playing.
  List<AdBreak> ads = const [];
  final Set<AdBreak> _wanted = {};

  /// A new listen: every ad is skipped again.
  void restart() => _wanted.clear();

  /// You jumped to [position] yourself.
  void jumpedTo(Duration position) {
    for (final ad in ads) {
      if (position >= ad.start && position < ad.end) _wanted.add(ad);
    }
  }

  /// Where to go on from [position]: the end of the ad there, or null if
  /// there's nothing to skip. [early] is how much sooner to jump, so the first
  /// moment of a loud ad isn't heard between two looks at the position.
  Duration? skipFrom(Duration position, {Duration early = Duration.zero}) {
    for (final ad in ads) {
      if (_wanted.contains(ad)) continue;
      // The last half second isn't worth a jump, and jumping to the end can
      // land just before it.
      if (position >= ad.start - early &&
          position < ad.end - const Duration(milliseconds: 500)) {
        return ad.end;
      }
    }
    return null;
  }
}

/// Playback preferences. For now these are fixed defaults; a later version
/// will let the user change them (and save their choice), so everything that
/// skips reads them from here: the full player, the notification and the
/// lock screen.
class PlaybackSettings {
  PlaybackSettings._();

  static Duration skipBack = const Duration(seconds: 15);
  static Duration skipForward = const Duration(seconds: 30);
}

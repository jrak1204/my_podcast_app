import 'package:flutter/foundation.dart';

import 'settings_store.dart';

/// Your download choices that apply to every show, kept between app starts.
/// How many episodes each show keeps is saved on the show itself.
class DownloadSettings extends ChangeNotifier {
  DownloadSettings._();

  static final DownloadSettings instance = DownloadSettings._();

  // Names in the settings table.
  static const mobileDataName = 'auto_download_mobile_data';
  static const deletePlayedName = 'delete_played_downloads';

  bool _mobileData = false;
  bool _deletePlayed = true;

  /// Whether downloads the app starts by itself may use mobile data.
  /// When false they wait for Wi-Fi.
  bool get mobileData => _mobileData;

  /// Whether a download is deleted once you finish its episode.
  bool get deletePlayed => _deletePlayed;

  /// Reads the saved choices. Call once in main(), before the first screen.
  /// Anything missing or unreadable gets its default.
  Future<void> load() async {
    var saved = <String, String>{};
    try {
      saved = await SettingsStore.all();
    } catch (e) {
      debugPrint('Could not read settings: $e');
    }
    _mobileData = saved[mobileDataName] == 'true';
    _deletePlayed = saved[deletePlayedName] != 'false';
    notifyListeners();
  }

  // The setters apply the choice straight away, then save it. They throw if
  // it could not be saved; the choice then lasts until the app is closed.

  Future<void> setMobileData(bool on) {
    _mobileData = on;
    notifyListeners();
    return SettingsStore.save(mobileDataName, '$on');
  }

  Future<void> setDeletePlayed(bool on) {
    _deletePlayed = on;
    notifyListeners();
    return SettingsStore.save(deletePlayedName, '$on');
  }
}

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
  static const storageLimitName = 'storage_limit_gb';

  /// The storage limits you can pick, in GB; 0 is Off.
  static const storageLimitChoices = [0, 1, 2, 5, 10];

  bool _mobileData = false;
  bool _deletePlayed = true;
  int _storageLimitGb = 0;

  /// Whether downloads the app starts by itself may use mobile data.
  /// When false they wait for Wi-Fi.
  bool get mobileData => _mobileData;

  /// Whether a download is deleted once you finish its episode.
  bool get deletePlayed => _deletePlayed;

  /// Past this many GB of downloads, auto-download starts nothing new.
  /// 0 means no limit.
  int get storageLimitGb => _storageLimitGb;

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
    _storageLimitGb = parseStorageLimit(saved[storageLimitName]);
    notifyListeners();
  }

  // The setters apply the choice straight away, then save it. They throw if
  // it could not be saved; the choice then lasts until the app is closed.

  Future<void> setMobileData(bool on) {
    _mobileData = on;
    notifyListeners();
    return SettingsStore.save(mobileDataName, '$on');
  }

  Future<void> setStorageLimit(int gb) {
    _storageLimitGb = gb;
    notifyListeners();
    return SettingsStore.save(storageLimitName, '$gb');
  }

  Future<void> setDeletePlayed(bool on) {
    _deletePlayed = on;
    notifyListeners();
    return SettingsStore.save(deletePlayedName, '$on');
  }
}

/// A saved storage limit, or Off if it isn't one of the choices.
int parseStorageLimit(String? saved) {
  final gb = int.tryParse(saved ?? '');
  return DownloadSettings.storageLimitChoices.contains(gb) ? gb! : 0;
}

/// "Off" or "2 GB".
String storageLimitLabel(int gb) => gb == 0 ? 'Off' : '$gb GB';

/// Whether downloads taking [bytes] are past a limit of [limitGb] GB
/// (counted in 1000s, like the sizes shown). Never with no limit.
bool isOverStorageLimit(int bytes, int limitGb) =>
    limitGb > 0 && bytes > limitGb * 1000 * 1000 * 1000;

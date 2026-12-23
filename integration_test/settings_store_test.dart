// Runs on the emulator (real SQLite), not on the PC:
//   flutter test integration_test/settings_store_test.dart -d emulator-5554
// Note: this reinstalls the app, which wipes its data.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:podcast_app/download_settings.dart';
import 'package:podcast_app/playback_settings.dart';
import 'package:podcast_app/settings_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final settings = PlaybackSettings.instance;

  Future<void> clear() async {
    await SettingsStore.delete(PlaybackSettings.skipBackName);
    await SettingsStore.delete(PlaybackSettings.skipForwardName);
    await SettingsStore.delete(PlaybackSettings.speedName);
    await SettingsStore.delete(PlaybackSettings.playNextName);
    await SettingsStore.delete(DownloadSettings.mobileDataName);
    await SettingsStore.delete(DownloadSettings.deletePlayedName);
  }

  // Before as well: the app may already have saved choices.
  setUp(clear);
  tearDown(clear);

  test('defaults when nothing is saved', () async {
    await settings.load();
    expect(settings.skipBack, const Duration(seconds: 15));
    expect(settings.skipForward, const Duration(seconds: 30));
    expect(settings.speed, 1.0);
    expect(settings.playNext, isTrue);
  });

  test('choices are saved and read back', () async {
    await settings.setSkipBack(const Duration(seconds: 5));
    await settings.setSkipBack(const Duration(seconds: 10));
    await settings.setSkipForward(const Duration(seconds: 45));
    await settings.setSpeed(1.75);
    await settings.setPlayNext(false);
    expect(await SettingsStore.all(), {
      PlaybackSettings.skipBackName: '10',
      PlaybackSettings.skipForwardName: '45',
      PlaybackSettings.speedName: '1.75',
      PlaybackSettings.playNextName: 'false',
    });
    await settings.load();
    expect(settings.skipBack, const Duration(seconds: 10));
    expect(settings.skipForward, const Duration(seconds: 45));
    expect(settings.speed, 1.75);
    expect(settings.playNext, isFalse);
  });

  test('download choices default, save and read back', () async {
    final downloads = DownloadSettings.instance;
    await downloads.load();
    expect(downloads.mobileData, isFalse);
    expect(downloads.deletePlayed, isTrue);
    await downloads.setMobileData(true);
    await downloads.setDeletePlayed(false);
    await downloads.load();
    expect(downloads.mobileData, isTrue);
    expect(downloads.deletePlayed, isFalse);
  });

  test('a damaged value falls back to its default', () async {
    await SettingsStore.save(PlaybackSettings.skipBackName, 'oops');
    await settings.load();
    expect(settings.skipBack, const Duration(seconds: 15));
  });
}

import 'package:flutter/material.dart';

import 'download_manager.dart';
import 'home_screen.dart';
import 'playback_settings.dart';
import 'player_service.dart';
import 'up_next.dart';

/// Lets code outside a screen (like the download manager) show a bottom
/// message on whichever screen is open.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PlaybackSettings.instance.load();
  // Background playback: keeps audio going when the app is in the
  // background and shows controls in the notification and lock screen.
  await PlayerService.instance.init();
  try {
    await UpNext.instance.load();
  } catch (e) {
    debugPrint('Could not read the queue: $e');
  }
  void showMessage(String message) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  PlayerService.instance.onProblem = showMessage;
  DownloadManager.instance.onFailure = showMessage;
  try {
    await DownloadManager.instance.init();
  } catch (e) {
    debugPrint('Downloads could not start: $e');
  }
  runApp(const PodcastApp());
}

class PodcastApp extends StatelessWidget {
  const PodcastApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Podcast App',
      scaffoldMessengerKey: messengerKey,
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple, useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

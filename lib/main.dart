import 'dart:async';

import 'package:flutter/material.dart';

import 'auto_download.dart';
import 'download_manager.dart';
import 'download_settings.dart';
import 'home_screen.dart';
import 'ignored_episodes.dart';
import 'playback_settings.dart';
import 'player_service.dart';
import 'up_next.dart';

/// Lets code outside a screen (like the download manager) show a bottom
/// message on whichever screen is open.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

/// Lets code outside a screen show a dialog over whichever screen is open.
final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PlaybackSettings.instance.load();
  await DownloadSettings.instance.load();
  // Background playback: keeps audio going when the app is in the
  // background and shows controls in the notification and lock screen.
  await PlayerService.instance.init();
  try {
    await UpNext.instance.load();
  } catch (e) {
    debugPrint('Could not read the queue: $e');
  }
  try {
    await IgnoredEpisodes.instance.load();
  } catch (e) {
    debugPrint('Could not read ignored episodes: $e');
  }
  void showMessage(String message) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  PlayerService.instance.onNextFailed = showNextFailed;
  PlayerService.instance.onEpisodeEnded =
      (feedUrl, episodeId, {required stillLoaded}) => unawaited(
        AutoDownloader.instance.episodeEnded(
          feedUrl,
          episodeId,
          stillLoaded: stillLoaded,
        ),
      );
  DownloadManager.instance.onFailure = showMessage;
  try {
    await DownloadManager.instance.init();
  } catch (e) {
    debugPrint('Downloads could not start: $e');
  }
  runApp(const PodcastApp());
  // After Home is up, so start-up isn't slower.
  unawaited(
    Future<void>.delayed(
      const Duration(seconds: 3),
      AutoDownloader.instance.checkAll,
    ),
  );
}

class PodcastApp extends StatelessWidget {
  const PodcastApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Serious Podcasts',
      scaffoldMessengerKey: messengerKey,
      navigatorKey: navigatorKey,
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple, useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

/// Playback stopped because the next episode couldn't be played. Stays until
/// you press OK, also if it happened with the screen off.
void showNextFailed(String title, String reason) {
  final context = navigatorKey.currentContext;
  if (context == null) return;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: const Text("Couldn't play the next episode"),
      content: Text('$title\n\n$reason'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

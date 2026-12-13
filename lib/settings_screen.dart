import 'package:flutter/material.dart';

import 'mini_player.dart';
import 'option_picker.dart';
import 'playback_settings.dart';

/// Choices you set once, opened by the gear on Home.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SettingsScreen());

  static String _seconds(Duration time) => '${time.inSeconds} seconds';

  Future<void> _pickSkip(
    BuildContext context, {
    required String title,
    required Duration current,
    required Future<void> Function(Duration) save,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await pickOption(
      context: context,
      title: title,
      options: PlaybackSettings.skipChoices,
      current: current,
      label: _seconds,
    );
    if (picked == null) return;
    try {
      await save(picked);
    } catch (e) {
      debugPrint('Could not save a setting: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not save that setting')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = PlaybackSettings.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          children: [
            ListTile(
              title: const Text('Skip back'),
              subtitle: Text(_seconds(settings.skipBack)),
              onTap: () => _pickSkip(
                context,
                title: 'Skip back',
                current: settings.skipBack,
                save: settings.setSkipBack,
              ),
            ),
            ListTile(
              title: const Text('Skip forward'),
              subtitle: Text(_seconds(settings.skipForward)),
              onTap: () => _pickSkip(
                context,
                title: 'Skip forward',
                current: settings.skipForward,
                save: settings.setSkipForward,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }
}

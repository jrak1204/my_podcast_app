import 'package:flutter/material.dart';

import 'option_picker.dart';
import 'playback_settings.dart';

/// Shows the playback speed and lets you pick another.
class SpeedButton extends StatelessWidget {
  const SpeedButton({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = PlaybackSettings.instance;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Tooltip(
        message: 'Playback speed',
        child: TextButton.icon(
          icon: const Icon(Icons.speed),
          label: Text(formatSpeed(settings.speed)),
          onPressed: () => pickAndSave(
            context: context,
            title: 'Playback speed',
            options: PlaybackSettings.speedChoices,
            current: settings.speed,
            label: formatSpeed,
            save: settings.setSpeed,
          ),
        ),
      ),
    );
  }
}

/// 1.0 -> "1×"; 1.75 -> "1.75×".
String formatSpeed(double speed) {
  final text = speed == speed.roundToDouble()
      ? speed.toStringAsFixed(0)
      : speed.toString();
  return '$text×';
}

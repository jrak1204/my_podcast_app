import 'package:flutter/material.dart';

import 'option_picker.dart';
import 'sleep_timer.dart';

/// Shows whether the sleep timer is running and lets you set it.
class SleepButton extends StatelessWidget {
  const SleepButton({super.key, required this.timer});

  final SleepTimer timer;

  Future<void> _pick(BuildContext context) async {
    const off = 'Turn off';
    final picked = await pickOption(
      context: context,
      title: 'Sleep timer',
      options: [
        for (final option in SleepOption.values) option.label,
        if (timer.option != null) off,
      ],
      current: timer.option?.label,
      label: (label) => label,
    );
    if (picked == null) return;
    if (picked == off) {
      timer.turnOff();
    } else {
      timer.start(SleepOption.values.firstWhere((o) => o.label == picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: timer,
      builder: (context, _) => Tooltip(
        message: 'Sleep timer',
        child: TextButton.icon(
          icon: Icon(
            timer.option == null ? Icons.bedtime_outlined : Icons.bedtime,
          ),
          label: Text(sleepLabel(timer.option, timer.timeLeft)),
          onPressed: () => _pick(context),
        ),
      ),
    );
  }
}

/// "Sleep" when off, "15 min" or "45 sec" while counting down, or
/// "End of episode".
String sleepLabel(SleepOption? option, Duration? left) {
  if (option == null) return 'Sleep';
  if (left == null) return option.label;
  final seconds = (left.inMilliseconds / 1000).ceil();
  return seconds < 60 ? '$seconds sec' : '${(seconds / 60).ceil()} min';
}

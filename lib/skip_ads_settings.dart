import 'package:flutter/material.dart';

import 'ad_checker.dart';
import 'groq_key.dart';
import 'groq_key_dialog.dart';
import 'option_picker.dart';
import 'show_artwork.dart';
import 'shows_store.dart';

/// The ad skipping part of Settings: your Groq key, and a switch per show.
class SkipAdsSettings extends StatelessWidget {
  const SkipAdsSettings({super.key, required this.shows});

  final List<Show> shows;

  Future<void> _switch(BuildContext context, Show show, bool on) async {
    if (on && !GroqKey.instance.isSet) {
      final add = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Add a Groq key first'),
          content: const Text(
            'Groq finds the ads: it turns the episode into text and marks '
            'them. That needs a free key from console.groq.com.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Add key'),
            ),
          ],
        ),
      );
      if (add == true && context.mounted) await showGroqKeyDialog(context);
      if (!GroqKey.instance.isSet || !context.mounted) return;
    }
    await saveSetting(
      ScaffoldMessenger.of(context),
      () => ShowsStore.setSkipAds(show.feedUrl, on),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([GroqKey.instance, AdChecker.instance]),
      builder: (context, _) {
        final key = GroqKey.instance;
        final waiting = pauseText(
          AdChecker.instance.pause,
          AdChecker.instance.limitUntil,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: const Text('Groq key'),
              subtitle: Text(
                !key.isSet
                    ? 'Needed to find ads'
                    : key.refused
                    ? 'Groq refused this key. Tap to change it'
                    : 'Saved',
              ),
              onTap: () => showGroqKeyDialog(context),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'For the shows you switch on, the audio of each download is '
                'sent to Groq, a company that finds the ads in it. The app '
                'then skips them. To hear one, rewind into it.',
              ),
            ),
            if (waiting != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  waiting,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            for (final show in shows)
              SwitchListTile(
                secondary: ShowArtwork(url: show.artworkUrl, size: 40),
                title: Text(show.title),
                value: show.skipAds,
                onChanged: (on) => _switch(context, show, on),
              ),
          ],
        );
      },
    );
  }
}

/// Why checking for ads stands still, or null if it doesn't.
String? pauseText(AdCheckPause pause, DateTime? until) => switch (pause) {
  AdCheckPause.none => null,
  AdCheckPause.noKey => 'Checking for ads is waiting for a Groq key',
  AdCheckPause.keyRefused => null, // Said at the key itself.
  AdCheckPause.noWifi => 'Checking for ads is waiting for Wi-Fi',
  AdCheckPause.groqLimit =>
    until == null
        ? "Groq's free limit is reached. Checking goes on by itself"
        : "Groq's free limit is reached. Checking goes on by itself at "
              '${until.hour}:${until.minute.toString().padLeft(2, '0')}',
};

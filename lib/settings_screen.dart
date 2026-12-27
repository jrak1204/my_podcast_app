import 'dart:async';

import 'package:flutter/material.dart';

import 'auto_download.dart';
import 'download_settings.dart';
import 'mini_player.dart';
import 'option_picker.dart';
import 'playback_settings.dart';
import 'show_artwork.dart';
import 'shows_store.dart';
import 'skip_ads_settings.dart';

/// Choices you set once, opened by the gear on Home.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SettingsScreen());

  static String _seconds(Duration time) => '${time.inSeconds} seconds';

  @override
  Widget build(BuildContext context) {
    final settings = PlaybackSettings.instance;
    final downloads = DownloadSettings.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: Listenable.merge([settings, downloads]),
        builder: (context, _) => ListView(
          children: [
            const _Heading('Playback'),
            ListTile(
              title: const Text('Skip back'),
              subtitle: Text(_seconds(settings.skipBack)),
              onTap: () => pickAndSave(
                context: context,
                title: 'Skip back',
                options: PlaybackSettings.skipChoices,
                label: _seconds,
                current: settings.skipBack,
                save: settings.setSkipBack,
              ),
            ),
            ListTile(
              title: const Text('Skip forward'),
              subtitle: Text(_seconds(settings.skipForward)),
              onTap: () => pickAndSave(
                context: context,
                title: 'Skip forward',
                options: PlaybackSettings.skipChoices,
                label: _seconds,
                current: settings.skipForward,
                save: settings.setSkipForward,
              ),
            ),
            SwitchListTile(
              title: const Text('Play next episode'),
              subtitle: const Text(
                'When an episode ends, play the next one in the list',
              ),
              value: settings.playNext,
              onChanged: (on) => saveSetting(
                ScaffoldMessenger.of(context),
                () => settings.setPlayNext(on),
              ),
            ),
            const _Heading('Downloads'),
            SwitchListTile(
              title: const Text('Auto-download on mobile data'),
              subtitle: const Text(
                'When off, episodes the app downloads by itself wait for '
                'Wi-Fi, and so does checking them for ads',
              ),
              value: downloads.mobileData,
              onChanged: (on) => saveSetting(
                ScaffoldMessenger.of(context),
                () => downloads.setMobileData(on),
              ),
            ),
            SwitchListTile(
              title: const Text('Delete played downloads'),
              subtitle: const Text(
                'Delete a download once you finish the episode',
              ),
              value: downloads.deletePlayed,
              onChanged: (on) => saveSetting(
                ScaffoldMessenger.of(context),
                () => downloads.setDeletePlayed(on),
              ),
            ),
            ListTile(
              title: const Text('Storage limit'),
              subtitle: Text(
                downloads.storageLimitGb == 0
                    ? 'Off'
                    : '${storageLimitLabel(downloads.storageLimitGb)}: '
                          'past it, auto-download pauses',
              ),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                final gb = await pickOption<int>(
                  context: context,
                  title: 'Storage limit',
                  options: DownloadSettings.storageLimitChoices,
                  current: downloads.storageLimitGb,
                  label: storageLimitLabel,
                );
                if (gb == null) return;
                await saveSetting(
                  messenger,
                  () => downloads.setStorageLimit(gb),
                );
                // Under a new, higher limit, paused shows can catch up now.
                unawaited(AutoDownloader.instance.checkAll());
              },
            ),
            const _Heading('Auto-download'),
            const _AutoDownloadList(),
            const _Heading('Skip ads'),
            const _SkipAds(),
          ],
        ),
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }
}

/// A small label above a group of settings.
class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

/// Every show you've added, with how many episodes it keeps downloaded.
/// Tap one to change it.
class _AutoDownloadList extends StatefulWidget {
  const _AutoDownloadList();

  @override
  State<_AutoDownloadList> createState() => _AutoDownloadListState();
}

class _AutoDownloadListState extends State<_AutoDownloadList> with _YourShows {
  Future<void> _change(Show show) async {
    final messenger = ScaffoldMessenger.of(context);
    final count = await pickOption(
      context: context,
      title: 'Episodes to keep downloaded',
      options: Show.autoDownloadChoices,
      current: show.autoDownload,
      label: autoDownloadCount,
    );
    if (count == null || !mounted) return;
    var order = show.autoDownloadOrder;
    if (count > 0) {
      final picked = await pickOption(
        context: context,
        title: 'Which episodes first',
        options: ReleaseOrder.values,
        current: order,
        label: (order) => order.label,
      );
      if (picked == null) return;
      order = picked;
    }
    await saveSetting(
      messenger,
      () =>
          ShowsStore.setAutoDownload(show.feedUrl, count: count, order: order),
    );
    unawaited(AutoDownloader.instance.check(show.feedUrl));
  }

  @override
  Widget build(BuildContext context) {
    final shows = _shows;
    if (shows == null) {
      return ListTile(
        title: Text(_failed ? 'Could not load your shows' : 'Loading…'),
      );
    }
    if (shows.isEmpty) {
      return const ListTile(title: Text('Add a show to choose its downloads'));
    }
    return Column(
      children: [
        for (final show in shows)
          ListTile(
            leading: ShowArtwork(url: show.artworkUrl, size: 40),
            title: Text(show.title),
            subtitle: Text(show.autoDownloadLabel),
            onTap: () => _change(show),
          ),
      ],
    );
  }
}

/// The ad skipping settings, once your shows are read.
class _SkipAds extends StatefulWidget {
  const _SkipAds();

  @override
  State<_SkipAds> createState() => _SkipAdsState();
}

class _SkipAdsState extends State<_SkipAds> with _YourShows {
  @override
  Widget build(BuildContext context) =>
      SkipAdsSettings(shows: _shows ?? const []);
}

/// Keeps your shows read while a part of this screen is open.
mixin _YourShows<T extends StatefulWidget> on State<T> {
  List<Show>? _shows;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    ShowsStore.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    ShowsStore.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final shows = await ShowsStore.all();
      if (mounted) setState(() => _shows = shows);
    } catch (e) {
      debugPrint('Could not read shows: $e');
      if (mounted) setState(() => _failed = true);
    }
  }
}

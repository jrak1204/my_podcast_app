import 'package:flutter/material.dart';

/// Slides up a list to pick one option from, with the current one marked.
/// Returns the picked option, or null if it was closed without picking.
Future<T?> pickOption<T>({
  required BuildContext context,
  required String title,
  required List<T> options,
  required T? current,
  required String Function(T option) label,
}) {
  return showModalBottomSheet<T>(
    context: context,
    // Lets a long list use more than half the screen.
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    title: Text(label(option)),
                    selected: option == current,
                    trailing: option == current ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.of(context).pop(option),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Lets you pick an option and saves it with [save]. Says so if it could not
/// be saved.
Future<void> pickAndSave<T>({
  required BuildContext context,
  required String title,
  required List<T> options,
  required T current,
  required String Function(T option) label,
  required Future<void> Function(T picked) save,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final picked = await pickOption(
    context: context,
    title: title,
    options: options,
    current: current,
    label: label,
  );
  if (picked == null) return;
  await saveSetting(messenger, () => save(picked));
}

/// Runs [save], and says so if the setting could not be saved.
Future<void> saveSetting(
  ScaffoldMessengerState messenger,
  Future<void> Function() save,
) async {
  try {
    await save();
  } catch (e) {
    debugPrint('Could not save a setting: $e');
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Could not save that setting')),
      );
  }
}

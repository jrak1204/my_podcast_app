import 'package:flutter/material.dart';

import 'groq.dart';
import 'groq_key.dart';

/// Lets you type, test, save or remove your Groq key. A saved key is never
/// shown again.
Future<void> showGroqKeyDialog(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const GroqKeyDialog());

class GroqKeyDialog extends StatefulWidget {
  const GroqKeyDialog({super.key, this.test = _missingModels});

  /// Asks Groq about a key: which of the models we need are missing. Tests
  /// pass their own.
  final Future<List<String>> Function(String key) test;

  static Future<List<String>> _missingModels(String key) =>
      Groq(key).missingModels();

  @override
  State<GroqKeyDialog> createState() => _GroqKeyDialogState();
}

class _GroqKeyDialogState extends State<GroqKeyDialog> {
  final _box = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _box.addListener(() => setState(() => _message = null));
  }

  @override
  void dispose() {
    _box.dispose();
    super.dispose();
  }

  /// What's typed, or else the saved key.
  String? get _key {
    final typed = _box.text.trim();
    return typed.isEmpty ? GroqKey.instance.value : typed;
  }

  Future<void> _test() async {
    final key = _key;
    if (key == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String message;
    try {
      final missing = await widget.test(key);
      message = missing.isEmpty
          ? 'This key works'
          : 'The key works, but Groq no longer has ${missing.join(' and ')}';
    } on GroqKeyRefused {
      message = 'Groq refused this key';
    } on GroqWait {
      message = 'Groq is busy. Try again later';
    } catch (e) {
      debugPrint('Could not test the key: ${e.runtimeType}');
      message = "Couldn't reach Groq";
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
    });
  }

  Future<void> _change(Future<void> Function() change) async {
    try {
      await change();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Could not change the key: ${e.runtimeType}');
      if (mounted) setState(() => _message = 'Could not save that');
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = GroqKey.instance.isSet;
    return AlertDialog(
      title: const Text('Groq key'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Make a free key at console.groq.com. It stays on this phone, '
            'encrypted, and is not in the backup.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _box,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: saved ? 'New key' : 'Key',
              border: const OutlineInputBorder(),
            ),
          ),
          if (_busy || _message != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_message ?? 'Testing…'),
            ),
        ],
      ),
      actions: [
        if (saved)
          TextButton(
            onPressed: _busy ? null : () => _change(GroqKey.instance.remove),
            child: const Text('Remove'),
          ),
        TextButton(
          onPressed: _busy || _key == null ? null : _test,
          child: const Text('Test key'),
        ),
        TextButton(
          onPressed: _busy || _box.text.trim().isEmpty
              ? null
              : () => _change(() => GroqKey.instance.save(_box.text.trim())),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

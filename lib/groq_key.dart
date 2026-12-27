import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Your key for Groq, kept in Android's encrypted storage and nowhere else:
/// not in the database, the backup or the logs. Screens only learn whether
/// there is one.
class GroqKey extends ChangeNotifier {
  GroqKey._();
  static final instance = GroqKey._();

  static const _name = 'groq_key';
  static const _storage = FlutterSecureStorage();

  String? _key;
  bool _refused = false;

  /// The key, for sending to Groq. Never show or log it.
  String? get value => _key;
  bool get isSet => _key != null;

  /// Groq said this key is wrong. Checks stop until there is a new one.
  bool get refused => _refused;

  /// Call once in main().
  Future<void> load() async {
    try {
      _key = await _storage.read(key: _name);
    } catch (e) {
      // Such as after moving to a new phone: the key has to be typed again.
      debugPrint('Could not read the Groq key: ${e.runtimeType}');
    }
    notifyListeners();
  }

  /// Throws if it can't be saved.
  Future<void> save(String key) async {
    await _storage.write(key: _name, value: key);
    _key = key;
    _refused = false;
    notifyListeners();
  }

  Future<void> remove() async {
    await _storage.delete(key: _name);
    _key = null;
    _refused = false;
    notifyListeners();
  }

  void markRefused() {
    _refused = true;
    notifyListeners();
  }
}

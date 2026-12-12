import 'dart:io';

/// Whether the phone can reach the internet right now. Used after something
/// failed to load, to pick the right message.
Future<bool> hasNetwork() async {
  try {
    final result = await InternetAddress.lookup(
      'example.com',
    ).timeout(const Duration(seconds: 5));
    return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
  } catch (_) {
    return false;
  }
}

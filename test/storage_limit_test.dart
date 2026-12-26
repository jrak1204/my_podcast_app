import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/download_settings.dart';

void main() {
  test('saved limits read back, anything else is Off', () {
    expect(parseStorageLimit('2'), 2);
    expect(parseStorageLimit('10'), 10);
    expect(parseStorageLimit('3'), 0);
    expect(parseStorageLimit(null), 0);
    expect(parseStorageLimit('lots'), 0);
  });

  test('labels', () {
    expect(storageLimitLabel(0), 'Off');
    expect(storageLimitLabel(5), '5 GB');
  });

  test('over the limit only past it, never with no limit', () {
    const gb = 1000 * 1000 * 1000;
    expect(isOverStorageLimit(3 * gb, 0), isFalse);
    expect(isOverStorageLimit(2 * gb, 2), isFalse);
    expect(isOverStorageLimit(2 * gb + 1, 2), isTrue);
    expect(isOverStorageLimit(1 * gb, 2), isFalse);
  });
}

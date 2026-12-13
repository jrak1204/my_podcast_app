import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/remove_show.dart';

void main() {
  test('the confirmation says how many downloads are deleted', () {
    expect(removeShowMessage(0), isNot(contains('deleted')));
    expect(removeShowMessage(1), startsWith('Its 1 download will'));
    expect(removeShowMessage(3), startsWith('Its 3 downloads will'));
  });
}

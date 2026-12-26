import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/episode_description.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  Episode episode(String description, {String? content}) => Episode(
    guid: 'a',
    title: 'a',
    description: description,
    length: 0,
    content: content,
  );

  test('the longer of the two texts is used', () {
    expect(descriptionOf(episode('Short')), 'Short');
    expect(
      descriptionOf(episode('Short', content: 'Much longer')),
      'Much longer',
    );
    expect(
      descriptionOf(episode('Much longer', content: 'Short')),
      'Much longer',
    );
  });

  test('an empty description counts as none', () {
    expect(descriptionOf(episode(' \n ', content: '')), isNull);
  });

  test('plain text keeps its line breaks, HTML is left alone', () {
    expect(asHtml('One\r\nTwo\nThree'), 'One<br>Two<br>Three');
    expect(asHtml('<p>One\nline</p>'), '<p>One\nline</p>');
    expect(asHtml('a < b\nc'), 'a < b<br>c');
  });

  test('bold and italics escaped once too often are repaired', () {
    expect(
      asHtml('<p>&lt;b&gt;Who:&lt;/b&gt; &lt;I&gt;me&lt;/I&gt;</p>'),
      '<p><b>Who:</b> <I>me</I></p>',
    );
    // Other escaped text is meant to be read.
    expect(asHtml('<p>&lt;script&gt;</p>'), '<p>&lt;script&gt;</p>');
  });

  test('only web and mail links open', () {
    expect(
      linkToOpen(' https://example.test/a ').toString(),
      'https://example.test/a',
    );
    expect(linkToOpen('http://example.test'), isNotNull);
    expect(linkToOpen('mailto:hi@example.test'), isNotNull);
    for (final link in [
      'javascript:alert(1)',
      'intent://x#Intent;end',
      'file:///sdcard/x',
      'tel:123',
      '#top',
      '/relative',
      'https://',
      '',
    ]) {
      expect(linkToOpen(link), isNull, reason: link);
    }
  });
}

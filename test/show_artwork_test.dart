import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/show_artwork.dart';

void main() {
  for (final url in [null, '']) {
    testWidgets('shows the podcast icon when the address is "$url"', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(child: ShowArtwork(url: url, size: 56)),
        ),
      );
      expect(find.byIcon(Icons.podcasts), findsOneWidget);
      expect(tester.getSize(find.byType(ShowArtwork)), const Size(56, 56));
    });
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/main.dart';

void main() {
  testWidgets('Home screen shows the title and Add button', (tester) async {
    await tester.pumpWidget(const PodcastApp());
    expect(find.text('Podcasts'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
  });
}
// Runs on the emulator (real SQLite), not on the PC:
//   flutter test integration_test/positions_store_test.dart -d emulator-5554
// Note: this reinstalls the app, which wipes its data.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:podcast_app/positions_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const id = 'https://example.test/feed.xml|pos-test';
  const hour = Duration(hours: 1);

  tearDown(() => PositionsStore.delete(id));

  test('save and find a position', () async {
    expect(await PositionsStore.find(id), isNull);
    await PositionsStore.save(
      episodeId: id,
      position: const Duration(minutes: 10),
      length: hour,
    );
    final found = await PositionsStore.find(id);
    expect(found?.position, const Duration(minutes: 10));
    expect(found?.length, hour);
    expect(found?.finished, isFalse);
    expect(found?.resumeAt, const Duration(minutes: 10));
  });

  test('saving again replaces the row', () async {
    await PositionsStore.save(
      episodeId: id,
      position: const Duration(minutes: 1),
      length: hour,
    );
    await PositionsStore.save(
      episodeId: id,
      position: const Duration(minutes: 2),
      length: hour,
    );
    final rows = (await PositionsStore.all()).where((r) => r.episodeId == id);
    expect(rows.length, 1);
    expect(rows.single.position, const Duration(minutes: 2));
  });

  test(
    'finished near the end, then cleared after replaying past 30 s',
    () async {
      await PositionsStore.save(
        episodeId: id,
        position: hour - const Duration(seconds: 10),
        length: hour,
      );
      expect((await PositionsStore.find(id))?.finished, isTrue);
      expect((await PositionsStore.find(id))?.resumeAt, Duration.zero);

      // Replaying: still finished at 10 s in.
      await PositionsStore.save(
        episodeId: id,
        position: const Duration(seconds: 10),
        length: null,
      );
      expect((await PositionsStore.find(id))?.finished, isTrue);
      // Length was kept from before.
      expect((await PositionsStore.find(id))?.length, hour);

      // Past 30 s: no longer finished.
      await PositionsStore.save(
        episodeId: id,
        position: const Duration(seconds: 45),
        length: hour,
      );
      expect((await PositionsStore.find(id))?.finished, isFalse);
    },
  );

  test('played to the end is finished', () async {
    await PositionsStore.save(
      episodeId: id,
      position: hour,
      length: hour,
      completed: true,
    );
    expect((await PositionsStore.find(id))?.finished, isTrue);
  });
}

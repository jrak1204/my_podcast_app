import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/ad_rules.dart';
import 'package:podcast_app/ad_skipper.dart';

void main() {
  Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());
  late AdSkipper skipper;
  setUp(
    () =>
        skipper = AdSkipper()
          ..ads = [AdBreak(s(0), s(30)), AdBreak(s(100), s(160))],
  );

  test('goes to the end of an ad, and leaves the rest alone', () {
    expect(skipper.skipFrom(s(0)), s(30));
    expect(skipper.skipFrom(s(30)), isNull);
    expect(skipper.skipFrom(s(99)), isNull);
    expect(skipper.skipFrom(s(100)), s(160));
    expect(skipper.skipFrom(s(159.7)), isNull);
  });

  test('jumps a moment early when asked', () {
    expect(skipper.skipFrom(s(99.8), early: s(0.3)), s(160));
    expect(skipper.skipFrom(s(99.6), early: s(0.3)), isNull);
  });

  test('an ad you jump into plays, the other one is still skipped', () {
    skipper.jumpedTo(s(120));
    expect(skipper.skipFrom(s(120)), isNull);
    expect(skipper.skipFrom(s(101)), isNull);
    expect(skipper.skipFrom(s(5)), s(30));
  });

  test('a jump over an ad, or to before it, changes nothing', () {
    skipper.jumpedTo(s(170));
    skipper.jumpedTo(s(90));
    expect(skipper.skipFrom(s(100)), s(160));
  });

  test('the ad stays wanted when the same results come in again', () {
    skipper
      ..jumpedTo(s(120))
      ..ads = [AdBreak(s(0), s(30)), AdBreak(s(100), s(160))];
    expect(skipper.skipFrom(s(120)), isNull);
  });

  test('a new listen skips every ad again', () {
    skipper
      ..jumpedTo(s(120))
      ..restart();
    expect(skipper.skipFrom(s(120)), s(160));
  });
}

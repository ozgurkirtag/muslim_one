import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_one/screens/qibla/direction.dart';
import 'package:muslim_one/widgets/ad_policy.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  for (final city in [
    ('Istanbul', 41.0082, 28.9784, 151.62),
    ('London', 51.5074, -0.1278, 118.99),
    ('New York', 40.7128, -74.006, 58.48),
    ('Sydney', -33.8688, 151.2093, 277.50),
    ('Jakarta', -6.2088, 106.8456, 295.15),
  ]) {
    test(city.$1, () {
      final bearing = bearingToKaaba(city.$2, city.$3);
      expect(bearing, closeTo(city.$4, 0.01));
      for (final heading in [0.0, 90.0, 180.0, 270.0, 359.9, city.$4]) {
        final angle = relativeAngle(bearing, heading);
        expect(angle, inInclusiveRange(-180, 180));
        expect((heading + angle) % 360, closeTo(city.$4, 0.01));
      }
    });
  }
  test('Istanbul distance', () {
    expect(
      Geolocator.distanceBetween(
            41.0082,
            28.9784,
            kaabaLatitude,
            kaabaLongitude,
          ) /
          1000,
      closeTo(2405, 1),
    );
  });
  test('North crossing and declination', () {
    expect(relativeAngle(1, 359), 2);
    expect(relativeAngle(359, 1), -2);
    expect(trueHeading(-5, 7), 2);
    expect(trueHeading(2, -7), 355);
    expect(relativeAngle(151.8, trueHeading(145.8, 6)), closeTo(0, 0.001));
  });
  test('Unreliable compass', () {
    for (final a in [null, -1.0, 30.0, 45.0, double.nan]) {
      expect(reliable(a), isFalse);
    }
    expect(reliable(15), isTrue);
  });
  test('Frequency cap and test inventory', () {
    final policy = AdPolicy();
    expect(policy.eligible(3, const Duration(seconds: 119)), isFalse);
    expect(policy.eligible(3, const Duration(seconds: 120)), isTrue);
    expect(policy.eligible(4, const Duration(seconds: 300)), isFalse);
    for (final id in [AdPolicy.banner, AdPolicy.interstitial]) {
      expect(id, startsWith('ca-app-pub-3940256099942544/'));
    }
  });
  test('Missing interstitial continues immediately', () {
    var calls = 0;
    AdSession().finishSettings(() => calls++);
    expect(calls, 1);
  });
}

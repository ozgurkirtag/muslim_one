import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_one/screens/prayer_times/cities.dart';
import 'package:timezone/data/latest_all.dart' as data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String db;
  setUpAll(() async {
    data.initializeTimeZones();
    db = await loadCities();
  });
  test('All indexed cities have usable IANA zones', () {
    final zones = <String>{};
    int count = 0;
    for (final row in const LineSplitter().convert(db)) {
      zones.add(row.split('\t')[6]);
      count++;
    }
    expect(count, greaterThan(230000));
    expect(
      zones.difference(tz.timeZoneDatabase.locations.keys.toSet()),
      isEmpty,
    );
  });
  test('Local aliases and Turkish folding', () {
    for (final (query, zone) in [
      ('İSTANBUL', 'Europe/Istanbul'),
      ('izmir', 'Europe/Istanbul'),
      ('Londra', 'Europe/London'),
      ('New York', 'America/New_York'),
      ('مكة', 'Asia/Riyadh'),
      ('Tokyo', 'Asia/Tokyo'),
    ]) {
      expect(findCities((db, query)).first[6], zone, reason: query);
    }
  });
  test('Legacy cities recover the zone using coordinates', () {
    expect(legacyZone((db, 'TR', 41.0082, 28.9784)), 'Europe/Istanbul');
    expect(legacyZone((db, 'US', 34.05, -118.24)), 'America/Los_Angeles');
  });
  test('Zone date, DST and non-integral offsets', () {
    final utc = DateTime.utc(2026, 7, 1, 22);
    expect(tz.TZDateTime.from(utc, tz.getLocation('Europe/Istanbul')).day, 2);
    expect(
      tz.TZDateTime.from(utc, tz.getLocation('Asia/Kathmandu')).minute,
      45,
    );
    final ny = tz.getLocation('America/New_York');
    expect(tz.TZDateTime.from(utc, ny).hour, 18);
    expect(tz.TZDateTime.from(DateTime.utc(2026, 1, 1, 22), ny).hour, 17);
  });
}

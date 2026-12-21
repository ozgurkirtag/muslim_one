import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:muslim_one/screens/calendar/almanac.dart';
import 'package:muslim_one/screens/calendar/reminders.dart';
import 'package:muslim_one/screens/prayer_times/place.dart';
import 'package:muslim_one/screens/prayer_times/prayer_times_screen.dart';
import 'package:muslim_one/screens/qibla/direction.dart';
import 'package:muslim_one/screens/qibla/qibla_screen.dart';
import 'package:muslim_one/widgets/ad_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as data;
import 'package:timezone/timezone.dart' as tz;

class Clock extends Fake implements Stopwatch {
  @override
  Duration elapsed = Duration.zero;
}

class Spot extends Fake implements InterstitialAd {
  @override
  FullScreenContentCallback<InterstitialAd>? fullScreenContentCallback;
  bool disposed = false;
  int shown = 0;
  bool fail = false;
  @override
  Future<void> show() async {
    if (fail) throw StateError('No activity');
    shown++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

const ny = PrayerCity(
  name: 'NY',
  country: 'US',
  code: 'US',
  latitude: 40.71,
  longitude: -74,
  zone: 'America/New_York',
);
void main() {
  setUpAll(data.initializeTimeZones);
  test(
    'Geo uncertainty rejects a misleading bearing near both singularities',
    () {
      expect(usablePosition(2405, 3000), isTrue);
      for (final d in [0.0, 1.0, 12.0, 20014.0]) {
        expect(usablePosition(d, 1000), isFalse);
      }
      for (final r in [0.0, -1.0, double.nan, double.infinity]) {
        expect(usablePosition(2405, r), isFalse);
      }
    },
  );
  testWidgets(
    'Qibla waits for user action and supports manual input without location',
    (t) async {
      await t.pumpWidget(const MaterialApp(home: QiblaScreen()));
      expect(find.byIcon(Icons.location_on_outlined), findsWidgets);
      await t.tap(find.byIcon(Icons.edit_location_alt_outlined));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField).first, '21,422487');
      await t.enterText(find.byType(TextFormField).last, '39.826206');
      await t.tap(find.byType(FilledButton).last);
      await t.pumpAndSettle();
      expect(find.byType(QiblaDial), findsNothing);
      expect(find.textContaining('uncertain'), findsOneWidget);
    },
  );
  test('2027 and 2028 observances and offset dates', () {
    for (final (y, i, day) in [
      (1448, 4, 20270104),
      (1448, 5, 20270122),
      (1448, 7, 20270305),
      (1448, 13, 20270516),
      (1449, 1, 20270615),
      (1449, 2, 20270813),
      (1449, 3, 20271202),
      (1449, 5, 20280111),
      (1449, 7, 20280222),
      (1450, 0, 20280525),
      (1450, 5, 20281230),
    ]) {
      for (var off = -2; off <= 2; off++) {
        if (i == 3 && off != 0) {
          final regaib = events(y, off)[i].date;
          expect(regaib.weekday, DateTime.thursday);
          expect(Hijri.at(regaib, off).day, inInclusiveRange(1, 7));
          continue;
        }
        expect(
          events(y, off)[i].date,
          DateTime.utc(day ~/ 10000, day ~/ 100 % 100, day % 100 - off),
        );
      }
    }
  });
  test(
    'Ramadan solar dates across international date line, leap years and DST',
    () {
      for (final p in [
        istanbul,
        ny,
        const PrayerCity(
          name: 'Kiritimati',
          country: 'KI',
          code: 'KI',
          latitude: 1.87,
          longitude: -157.43,
          zone: 'Pacific/Kiritimati',
        ),
        const PrayerCity(
          name: 'Apia',
          country: 'WS',
          code: 'WS',
          latitude: -13.83,
          longitude: -171.75,
          zone: 'Pacific/Apia',
        ),
        const PrayerCity(
          name: 'Sydney',
          country: 'AU',
          code: 'AU',
          latitude: -33.87,
          longitude: 151.21,
          zone: 'Australia/Sydney',
        ),
        const PrayerCity(
          name: 'Kathmandu',
          country: 'NP',
          code: 'NP',
          latitude: 27.71,
          longitude: 85.32,
          zone: 'Asia/Kathmandu',
        ),
      ]) {
        for (var y = 1447; y <= 1449; y++) {
          for (final row in ramadan(p, y, 0)) {
            expect(civil(row.imsak), row.date);
            expect(civil(row.iftar), row.date);
            expect(row.iftar.isAfter(row.imsak), isTrue);
          }
        }
      }
    },
  );
  test(
    'Suhoor expires at Fajr and all settings respect city time and DST',
    () async {
      SharedPreferences.setMockInitialValues({
        'sahur': true,
        'iftar': true,
        'holy': true,
        'calendarTR': false,
      });
      final p = await SharedPreferences.getInstance();
      final now = DateTime.utc(2026, 2, 1);
      for (final lead in [15, 30, 45, 60, 90]) {
        await p.setInt('leadS', lead);
        await p.setInt('leadI', 10);
        final items = reminders(p, ny, now);
        final ats = items.map((r) => r['at'] as int).toList();
        expect(ats, orderedEquals([...ats]..sort()));
        for (final row in ramadan(ny, 1447, 0)) {
          final start = row.imsak.subtract(Duration(minutes: lead));
          expect(
            items.singleWhere(
              (r) => r['at'] == start.millisecondsSinceEpoch,
            )['until'],
            row.imsak.millisecondsSinceEpoch,
          );
          expect(
            ats,
            contains(
              row.iftar
                  .subtract(const Duration(minutes: 10))
                  .millisecondsSinceEpoch,
            ),
          );
        }
        expect(
          ats,
          contains(
            tz.TZDateTime(
              tz.getLocation(ny.zone),
              2026,
              3,
              20,
              9,
            ).millisecondsSinceEpoch,
          ),
        );
      }
    },
  );
  test('Reject malformed service times', () {
    expect(prayerClock('6:18 (+03)'), '06:18');
    for (final time in [
      null,
      '24:00',
      '12:60',
      '--:--',
      '123:44',
      '07:21:45',
    ]) {
      expect(() => prayerClock(time), throwsFormatException);
    }
  });
  testWidgets(
    'After Isha use the next city date through spring DST, not today’s Fajr',
    (t) async {
      SharedPreferences.setMockInitialValues({
        cityKey: jsonEncode(ny.toJson()),
      });
      final urls = <String>[];
      final client = MockClient((req) async {
        final d = req.url.pathSegments.last;
        urls.add(d);
        return http.Response(
          jsonEncode({
            'code': 200,
            'data': {
              'date': {
                'gregorian': {'date': d},
              },
              'meta': {'timezone': ny.zone},
              'timings': {
                'Fajr': d == '07-03-2026' ? '05:12' : '06:10',
                'Sunrise': '07:15',
                'Dhuhr': '12:00',
                'Asr': '15:00',
                'Maghrib': '18:00',
                'Isha': '19:00',
              },
            },
          }),
          200,
        );
      });
      await t.pumpWidget(
        MaterialApp(
          home: PrayerTimesScreen(
            client: client,
            clock: () => DateTime.utc(2026, 3, 8, 3),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(urls, ['07-03-2026', '08-03-2026']);
      expect(find.textContaining('07:10:00'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );

  for (final mode in [
    'shown',
    'late',
    'expired',
    'disabled',
    'failure',
    'background',
  ]) {
    testWidgets('Section transition with $mode ad', (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final clock = Clock();
      final spot = Spot();
      final requests = <InterstitialAdLoadCallback>[];
      final session = AdSession.testing(clock, ({
        required adUnitId,
        required request,
        required adLoadCallback,
      }) async {
        expect(adUnitId, 'ca-app-pub-3940256099942544/1033173712');
        requests.add(adLoadCallback);
      });
      await session.enterSection();
      expect(session.gate.visits, 0);
      session.enabled.value = true;
      clock.elapsed = const Duration(seconds: 119);
      for (var i = 0; i < 3; i++) {
        await session.enterSection();
      }
      expect(requests, hasLength(1));
      expect(session.gate.due(clock.elapsed),false);
      clock.elapsed = AdPolicy.interval;
      await session.enterSection();
      await session.enterSection();
      expect(requests, hasLength(1));
      if (mode != 'late') requests.single.onAdLoaded(spot);
      if (mode == 'expired') clock.elapsed += AdPolicy.lifetime;
      if (mode == 'disabled') session.enabled.value = false;
      if (mode == 'failure') spot.fail = true;
      if (mode == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      }
      var next = 0;
      await session.finishSection(() => next++);
      if (mode == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
      if (mode == 'shown') {
        expect(spot.shown, 1);
        expect(next, 0);
        await session.finishSection(() => next++);
        spot.fullScreenContentCallback!.onAdDismissedFullScreenContent!(spot);
        spot.fullScreenContentCallback!.onAdDismissedFullScreenContent!(spot);
        expect(session.gate.visits, 0);
        clock.elapsed += const Duration(seconds: 119);
        for (var i = 0; i < 3; i++) {
          await session.enterSection();
        }
        expect(requests, hasLength(2));
        clock.elapsed += const Duration(seconds: 1);
        await session.enterSection();
        expect(requests, hasLength(2));
      } else {
        if (mode == 'late') {
          session.discard();
          requests.single.onAdLoaded(spot);
        }
        expect(spot.shown, 0);
      }
      expect(next, 1);
      expect(spot.disposed, isTrue);
    });
  }
}

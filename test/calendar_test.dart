import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_one/core/theme/app_theme.dart';
import 'package:muslim_one/screens/calendar/almanac.dart';
import 'package:muslim_one/screens/calendar/calendar_screen.dart';
import 'package:muslim_one/screens/calendar/reminders.dart';
import 'package:muslim_one/screens/prayer_times/place.dart';
import 'package:muslim_one/widgets/ad_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);
  for (final pair in [
    (1447, '2026-02-19', '2026-03-20'),
    (1448, '2027-02-08', '2027-03-09'),
    (1449, '2028-01-28', '2028-02-26'),
  ]) {
    test('Diyanet Ramadan and Eid ${pair.$1}', () {
      final list = ramadan(istanbul, pair.$1, 0);
      expect(list.first.date, DateTime.parse('${pair.$2}T00:00:00Z'));
      expect(plus(list.last.date, 1), DateTime.parse('${pair.$3}T00:00:00Z'));
      expect(list.length, 29);
      for (final row in list) {
        expect(civil(row.imsak), row.date);
        expect(row.imsak.hour, inInclusiveRange(4, 7));
        expect(row.iftar.hour, inInclusiveRange(17, 20));
        expect(row.imsak.timeZoneOffset, const Duration(hours: 3));
      }
    });
  }
  test('Year boundaries and every month in 100 years', () {
    for (int y = 1400; y < 1500; y++) {
      for (int m = 1; m <= 12; m++) {
        final d = Hijri.start(y, m, 0);
        final next = m == 12
            ? Hijri.start(y + 1, 1, 0)
            : Hijri.start(y, m + 1, 0);
        expect(next.difference(d).inDays, anyOf(29, 30));
        final h = Hijri.at(d, 0);
        expect((h.year, h.month, h.day), (y, m, 1));
      }
    }
  });
  test('Kandil, Arafah, offset and New Year', () {
    final holy = events(1448, 0);
    expect(holy[3].date, DateTime.utc(2026, 12, 10));
    expect(holy[7].date, DateTime.utc(2027, 3, 5));
    expect(holy[12].date, DateTime.utc(2027, 5, 15));
    for (var n = -2; n <= 2; n++) {
      final d = Hijri.start(1448, 9, n);
      expect(d, DateTime.utc(2027, 2, 8 - n));
      expect(Hijri.at(d, n).day, 1);
      expect(Hijri.at(plus(d, -1), n).month, 8);
    }
  });
  test(
    'New York DST uses city offset and exact boundary skips elapsed time',
    () {
      const ny = PrayerCity(
        name: 'NY',
        country: 'USA',
        code: 'US',
        latitude: 40.71,
        longitude: -74,
        zone: 'America/New_York',
      );
      final rows = ramadan(ny, 1447, 0);
      final a = rows.firstWhere((r) => r.date == DateTime.utc(2026, 3, 7));
      final b = rows.firstWhere((r) => r.date == DateTime.utc(2026, 3, 8));
      expect(a.imsak.timeZoneOffset, const Duration(hours: -5));
      expect(b.imsak.timeZoneOffset, const Duration(hours: -4));
      expect(nextTime(rows, a.imsak, true), b.imsak);
      expect(nextTime(rows, a.imsak, false), a.iftar);
      expect(nextTime(rows, rows.last.iftar, false), isNull);
      expect(
        remaining(b.imsak, b.imsak.subtract(const Duration(seconds: 61))),
        '00:01:01',
      );
      expect(remaining(a.imsak, b.imsak), '00:00:00');
    },
  );
  test(
    'Reminders are opt-in and use absolute timestamps only in the future',
    () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      final now = tz.TZDateTime(tz.getLocation(istanbul.zone), 2027, 2, 8);
      expect(reminders(p, istanbul, now), isEmpty);
      await p.setBool('sahur', true);
      await p.setInt('leadS', 60);
      final list = reminders(p, istanbul, now);
      expect(
        list.first['at'],
        FastDay.forCity(
          istanbul,
          now,
        ).imsak.subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
      );
      expect(
        list.every((e) => (e['at'] as int) > now.millisecondsSinceEpoch),
        isTrue,
      );
    },
  );
  test('Cooldown does not consume three visits, display resets them', () {
    final gate = SettingsGate()
      ..enter()
      ..enter();
    expect(gate.due(const Duration(minutes: 7)), isFalse);
    gate.enter();
    expect(gate.due(const Duration(seconds: 119)), isFalse);
    gate.enter();
    expect(gate.due(const Duration(seconds: 120)), isTrue);
    gate.shown();
    expect(gate.due(const Duration(minutes: 7)), isFalse);
  });
  for (final lang in ['tr', 'en']) {
    for (final width in [320.0, 412.0]) {
      testWidgets('$lang $width offline screens', (t) async {
        SharedPreferences.setMockInitialValues({});
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = Size(width, 760);
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            locale: Locale(lang),
            supportedLocales: const [Locale('tr'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: width == 320 ? ThemeData.light() : AppTheme.dark,
            home: CalendarScreen(clock: () => DateTime.utc(2027, 2, 10, 10)),
          ),
        );
        await t.pumpAndSettle();
        expect(
          find.text(lang == 'tr' ? 'Ramazan’ın 3. günü' : 'Day 3 of Ramadan'),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
        await t.tap(find.text(lang == 'tr' ? 'Dini günler' : 'Holy days'));
        await t.pumpAndSettle();
        expect(
          find.text(lang == 'tr' ? '3 Ramazan 1448' : '3 Ramadan 1448'),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}

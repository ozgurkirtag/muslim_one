import 'package:muslim_one/controllers/theme_choice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_one/screens/home/home_screen.dart';
import 'package:muslim_one/screens/home/prayer_header.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('Next time advances exactly on the boundary and after Isha', () {
    const rows = ['06:12', '08:02', '12:56', '15:14', '18:05', '19:21'];
    final noon = tz.TZDateTime(tz.UTC, 2026, 12, 31, 12, 56);
    expect(nextTimeAt(noon, rows, '06:13')?.index, 3);
    final night = tz.TZDateTime(tz.UTC, 2026, 12, 31, 23, 59);
    expect(
      nextTimeAt(night, rows, '06:13')?.left,
      const Duration(hours: 6, minutes: 14),
    );
    expect(nextTimeAt(night, rows, null), isNull);
  });
  for (final lang in ['tr', 'en']) {
    for (final brightness in Brightness.values) {
      for (final width in [320, 412, 720]) {
        testWidgets('Home $lang $brightness $width', (t) async {
          ThemeChoice.instance.value = ThemeMode.system;
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = Size(width.toDouble(), 680);
          addTearDown(t.view.reset);
          SharedPreferences.setMockInitialValues({
            'digital_tasbih_count': 12345,
            'digital_tasbih_dhikr_name': 'Test',
            'verifiedClock': 'invalid',
            'dayGoal': 81,
          });
          await t.pumpWidget(
            MaterialApp(
              locale: Locale(lang),
              supportedLocales: const [Locale('tr'), Locale('en')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Builder(
                builder: (c) => MediaQuery(
                  data: MediaQuery.of(c).copyWith(
                    platformBrightness: brightness,
                    textScaler: TextScaler.linear(width == 320 ? 1.65 : 1),
                  ),
                  child: const HomeScreen(),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(find.text('Test'), findsOneWidget);
          expect(find.text('0 / 81'), findsOneWidget);
          expect(
            find.text(
              lang == 'tr' ? 'Ramazan İmsakiyesi' : 'Ramadan timetable',
            ),
            findsOneWidget,
          );
          expect(
            find.text(lang == 'tr' ? 'Hicri Takvim' : 'Hijri calendar'),
            findsOneWidget,
          );
          expect(
            find.text(lang == 'tr' ? 'Paylaşım kartları' : 'Share cards'),
            findsOneWidget,
          );
          expect(find.byType(PrayerHeader), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        });
      }
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_one/screens/home/cards.dart';
import 'package:muslim_one/screens/home/daily.dart';
import 'package:muslim_one/screens/home/progress.dart';
import 'package:muslim_one/screens/calendar/almanac.dart';
import 'package:muslim_one/screens/calendar/reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'Custom reminders persist minutes, including midnight and rollover',
    () async {
      SharedPreferences.setMockInitialValues({
        'morningMinutes': 0,
        'eveningMinutes': 18 * 60 + 47,
      });
      final p = await SharedPreferences.getInstance();
      final now = DateTime(2026, 12, 31, 18, 46);
      final city = selectedCity(p);
      expect(reminders(p, city, now), isEmpty);
      await p.setBool('morning', true);
      await p.setBool('evening', true);
      await p.reload();
      final rows = reminders(p, city, now);
      expect(rows.first['dailyMinute'], 47);
      expect(
        rows.first['at'],
        DateTime(2026, 12, 31, 18, 47).millisecondsSinceEpoch,
      );
      expect(rows.last['at'], DateTime(2027, 1, 1).millisecondsSinceEpoch);
      await p.setInt('morningMinutes', 1440);
      expect(reminderMinutes(p, 'morning'), 480);
    },
  );

  TestWidgetsFlutterBinding.ensureInitialized();
  test('Daily totals survive reset and cross year boundaries', () async {
    SharedPreferences.setMockInitialValues({'digital_tasbih_count': 17});
    final p = await SharedPreferences.getInstance();
    final start = DateTime(2026, 12, 31, 23, 59);
    await Future.wait(List.generate(40, (_) => recordTap(start)));
    final end = DateTime(2027, 1, 1);
    await recordTap(end);
    expect(week(p, end), [0, 0, 0, 0, 0, 40, 1]);
    expect(p.getInt('digital_tasbih_count'), 17);
    expect(week(p, DateTime(2027, 1, 8)).reduce((a, b) => a + b), 0);
  });
  test('Reminders default off and roll forward independently', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final city = selectedCity(p);
    final day = DateTime(2026, 12, 20, 10);
    expect(reminders(p, city, day), isEmpty);
    await p.setBool('morning', true);
    await p.setBool('evening', true);
    final list = reminders(p, city, day);
    expect(list.map((e) => e['dailyHour']), [20, 8]);
    expect(list.first['at'], DateTime(2026, 12, 20, 20).millisecondsSinceEpoch);
    expect(list.last['at'], DateTime(2026, 12, 21, 8).millisecondsSinceEpoch);
    await p.setBool('evening', false);
    expect(reminders(p, city, day).single['dailyHour'], 8);
    for (final d in [day, DateTime(2027, 6, 21)]) {
      final values = clocks(istanbul, d);
      expect(values.length, 6);
      expect(values, orderedEquals([...values]..sort()));
    }
  });
  test(
    'Every rotation preserves citations and separately labels greetings',
    () {
      for (int i = 1; i <= 60; i++) {
        final v = readings(DateTime(2027, 1, i), 'tr');
        expect(v.length, 13);
        expect(v[0].source, contains('Kur’an'));
        expect(v[3].source, contains(RegExp('Bukhari|Muslim')));
        expect(v.sublist(4, 7).every((x) => x.source == 'Tebrik mesajı'), true);
        expect(v.last.source, contains('59:24'));
      }
    },
  );
  testWidgets(
    'Daily panel restores saved name and goal without notifications',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'digital_tasbih_count': 23,
        'digital_tasbih_dhikr_name': 'Test',
        'dayGoal': 78,
      });
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: DailyPanel())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Test'), findsOneWidget);
      expect(find.text('0 / 78'), findsOneWidget);
      await tester.ensureVisible(find.text('Reminders'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reminders'));
      await tester.pumpAndSettle();
      expect(find.byType(SwitchListTile), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('time-morning')));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final p = await SharedPreferences.getInstance();
      expect(p.getInt('morningMinutes'), 480);
      expect(p.getBool('morning'), isNot(true));
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Story and square previews fit a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Gallery(readings(DateTime(2026, 12, 20), 'tr'), 'tr', 0),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ShareArt)), const Size(720, 1280));
    await tester.tap(find.text('Kare 1:1'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ShareArt)), const Size(720, 720));
  });
}

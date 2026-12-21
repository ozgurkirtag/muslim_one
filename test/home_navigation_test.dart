import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_one/screens/home/home_screen.dart';
import 'package:muslim_one/screens/calendar/calendar_screen.dart';
import 'package:muslim_one/screens/home/cards.dart';
import 'package:muslim_one/core/routes/app_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('All home destinations and cards open and return', (t) async {
    SharedPreferences.setMockInitialValues({
      'digital_tasbih_count': 27,
      'digital_tasbih_dhikr_name': 'Saved',
      'dayGoal': 81,
    });
    final nav = GlobalKey<NavigatorState>();
    t.view.physicalSize = const Size(390, 840);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: const HomeScreen(),
        onGenerateRoute: (r) => MaterialPageRoute(
          builder: (_) => Scaffold(body: Text('route ${r.name}')),
        ),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }

    Future<void> back() async {
      nav.currentState!.pop();
      await t.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
    }

    for (final e in {
      'Saved': AppRoutes.digitalTasbih,
      'Digital Tasbih': AppRoutes.digitalTasbih,
      'Qibla Finder': AppRoutes.qibla,
      'Asma ul Husna': AppRoutes.asmaNames,
      'What Should I Recite?': AppRoutes.recitePrograms,
      'Daily Dhikr': AppRoutes.dailyDhikr,
      'Time left': AppRoutes.prayerTimes,
    }.entries) {
      await tap(find.textContaining(e.key));
      expect(find.text('route ${e.value}'), findsOneWidget);
      await back();
    }
    for (final k in ['Ramadan timetable', 'Hijri calendar']) {
      await tap(find.text(k));
      expect(
        t.widget<CalendarScreen>(find.byType(CalendarScreen)).calendar,
        k.startsWith('Hijri'),
      );
      await back();
    }
    for (final k in [
      'Duas',
      'Weekly summary',
      'Widgets',
      'Reminders',
      'Daily goal',
      'Share cards',
    ]) {
      await tap(find.text(k));
      expect(nav.currentState!.canPop(), true);
      if (k == 'Share cards') expect(find.byType(Gallery), findsOneWidget);
      await back();
    }
    for (final title in [
      'Daily prayer',
      'Daily dhikr',
      'Daily hadith',
      'Daily verse',
    ]) {
      await tap(find.byTooltip('Next'));
      expect(find.text(title), findsOneWidget);
    }
    await t.pumpWidget(const SizedBox());
  });
}

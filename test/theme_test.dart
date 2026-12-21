import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_one/controllers/theme_choice.dart';
import 'package:muslim_one/screens/home/home_screen.dart';
import 'package:muslim_one/screens/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Restores existing preferences without overwriting them', () async {
    for (final key in [ThemeChoice.key, 'themeMode', 'theme_mode']) {
      SharedPreferences.setMockInitialValues({key: 'light', 'dayGoal': 73});
      final choice = ThemeChoice();
      await choice.load();
      expect(choice.value, ThemeMode.light);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(key), 'light');
      expect(prefs.getInt('dayGoal'), 73);
    }
  });
  testWidgets(
    'Dark first launch, three settings and system changes survive reload',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      final choice = ThemeChoice.instance;
      await choice.load();
      final dispatcher = t.binding.platformDispatcher;
      dispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(dispatcher.clearPlatformBrightnessTestValue);
      await t.pumpWidget(
        MaterialApp(
          home: const HomeScreen(),
          routes: {'/settings': (_) => const SettingsScreen()},
        ),
      );
      await t.pumpAndSettle();
      Brightness color() =>
          Theme.of(t.element(find.byType(Scaffold).last)).brightness;
      expect(color(), Brightness.dark);
      await t.tap(find.byTooltip('Settings'));
      await t.pumpAndSettle();
      for (final mode in [ThemeMode.light, ThemeMode.dark, ThemeMode.system]) {
        final label = {
          ThemeMode.light: 'Light theme',
          ThemeMode.dark: 'Dark theme',
          ThemeMode.system: 'System theme',
        }[mode]!;
        await t.tap(find.text(label));
        await t.pumpAndSettle();
        expect(
          color(),
          mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
        );
        final second = ThemeChoice();
        await second.load();
        expect(second.value, mode);
      }
      await t.pageBack();
      await t.pumpAndSettle();
      expect(color(), Brightness.light);
      dispatcher.platformBrightnessTestValue = Brightness.dark;
      await t.pumpAndSettle();
      expect(color(), Brightness.dark);
      await t.pumpWidget(const SizedBox());
    },
  );
}

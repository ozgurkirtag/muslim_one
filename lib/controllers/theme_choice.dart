import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_theme.dart';

class ThemeChoice extends ValueNotifier<ThemeMode> {
  ThemeChoice() : super(ThemeMode.dark);
  static final instance = ThemeChoice();
  static const key = 'selected_app_theme';
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw =
        prefs.get(key) ??
        prefs.get('themeMode') ??
        prefs.get('theme_mode') ??
        prefs.get('darkMode');
    value = switch (raw) {
      'light' || 'ThemeMode.light' || false || 1 => ThemeMode.light,
      'system' || 'ThemeMode.system' || 0 => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  Future<void> choose(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    if (await prefs.setString(key, mode.name)) value = mode;
  }
}

class Appearance extends StatelessWidget {
  const Appearance({required this.builder, super.key});
  final WidgetBuilder builder;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: ThemeChoice.instance,
    builder: (context, mode, _) {
      final light =
          mode == ThemeMode.light ||
          (mode == ThemeMode.system &&
              MediaQuery.platformBrightnessOf(context) == Brightness.light);
      return Theme(
        data: light
            ? ThemeData(
                useMaterial3: true,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xff23665e),
                  primary: const Color(0xff136158),
                  surface: Colors.white,
                ),
                scaffoldBackgroundColor: const Color(0xfff8f6ef),
              )
            : AppTheme.dark,
        child: Builder(builder: builder),
      );
    },
  );
}

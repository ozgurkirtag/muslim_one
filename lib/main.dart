import 'play_updates.dart';
import 'widgets/banner_ad_widget.dart';
import 'controllers/theme_choice.dart';
import 'screens/calendar/reminders.dart';
import 'widgets/ad_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'controllers/app_locale_controller.dart';
import 'core/constants/app_strings.dart';
import 'core/localization/app_localization.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'screens/asma/asma_names_screen.dart';
import 'screens/daily_dhikr/daily_dhikr_screen.dart';
import 'screens/digital_tasbih/digital_tasbih_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/prayer_times/prayer_times_screen.dart';
import 'screens/qibla/qibla_screen.dart';
import 'screens/recite/recite_programs_screen.dart';
import 'screens/settings/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppLocaleController.instance.load();
  await ThemeChoice.instance.load();
  runApp(const MuslimOneApp());
  bridge.setMethodCallHandler((call) async {
    if (call.method == "open") openWidget(call.arguments);
  });
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final language = AppLocaleController.instance.locale ??
        WidgetsBinding.instance.platformDispatcher.locale;
    PlayUpdates.start(language.languageCode == 'tr').then((_) => ads.initialize());
    refreshReminders();
    try {
      openWidget(await bridge.invokeMethod<String>("initial"));
    } catch (_) {}
  });
}

final appNav = GlobalKey<NavigatorState>();
void openWidget(Object? route) {
  if (route == AppRoutes.digitalTasbih || route == AppRoutes.prayerTimes) {
    final nav = appNav.currentState;
    if (nav == null) return;
    nav.popUntil((r) => r.isFirst || r.settings.name == route);
    if (nav.canPop()) return;
    nav.pushNamed(route as String);
  }
}

class MuslimOneApp extends StatelessWidget {
  const MuslimOneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppLocaleController.instance,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: appNav,
          navigatorObservers: [bannerRoutes],
          builder: (context, child) => BannerFrame(child: child!),
          onGenerateTitle: (context) =>
              Localizations.localeOf(context).languageCode == 'tr'
              ? 'Muslim One - Zikirmatik'
              : AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          supportedLocales: AppLocalization.supportedLocales,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          locale: AppLocaleController.instance.locale,
          localeResolutionCallback: (locale, supportedLocales) {
            if (locale == null) {
              return const Locale('en');
            }

            for (final supportedLocale in supportedLocales) {
              if (supportedLocale.languageCode == locale.languageCode) {
                return supportedLocale;
              }
            }

            return const Locale('en');
          },
          initialRoute: AppRoutes.home,
          routes: {
            AppRoutes.home: (_) => const HomeScreen(),
            AppRoutes.digitalTasbih: (_) => const DigitalTasbihScreen(),
            AppRoutes.recitePrograms: (_) => const ReciteProgramsScreen(),
            AppRoutes.asmaNames: (_) => const AsmaNamesScreen(),
            AppRoutes.dailyDhikr: (_) => const DailyDhikrScreen(),
            AppRoutes.settings: (_) => const SettingsScreen(),
            AppRoutes.prayerTimes: (_) => const PrayerTimesScreen(),
            AppRoutes.qibla: (_) => const QiblaScreen(),
          },
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import '../../controllers/theme_choice.dart';
import '../../core/localization/app_localization.dart';
import '../../core/routes/app_routes.dart';
import '../../widgets/ad_policy.dart';
import '../../widgets/banner_ad_widget.dart';
import 'daily.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Appearance(builder: _home);
  Widget _home(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return Directionality(
      textDirection: AppLocalization.isRtl(context)
          ? TextDirection.rtl
          : TextDirection.ltr,
      child: Scaffold(
        bottomNavigationBar: const SafeArea(
          bottom: false,
          top: false,
          child: BannerAdWidget(),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.nights_stay_rounded,
                        size: 30,
                        color: light
                            ? const Color(0xff996c10)
                            : const Color(0xfff6d77b),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Muslim One',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 23,
                            letterSpacing: -.5,
                            color: light
                                ? const Color(0xff152927)
                                : Colors.white,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: AppLocalization.text(context, const {
                          'tr': 'Ayarlar',
                          'en': 'Settings',
                          'ar': 'الإعدادات',
                          'fr': 'Paramètres',
                          'de': 'Einstellungen',
                          'es': 'Ajustes',
                          'id': 'Pengaturan',
                          'ms': 'Tetapan',
                          'ur': 'ترتیبات',
                          'ru': 'Настройки',
                        }),
                        onPressed: () {
                          ads.enterSettings();
                          Navigator.pushNamed(context, AppRoutes.settings);
                        },
                        icon: const Icon(Icons.settings_outlined, size: 26),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const DailyPanel(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

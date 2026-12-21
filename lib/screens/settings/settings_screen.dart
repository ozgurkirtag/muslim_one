import '../../controllers/theme_choice.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../../widgets/ad_policy.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../controllers/app_locale_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_localization.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const Map<String, String> _titles = {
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
  };

  static const Map<String, String> _language = {
    'tr': 'Uygulama Dili',
    'en': 'App Language',
    'ar': 'لغة التطبيق',
    'fr': 'Langue de l’application',
    'de': 'App-Sprache',
    'es': 'Idioma de la aplicación',
    'id': 'Bahasa Aplikasi',
    'ms': 'Bahasa Aplikasi',
    'ur': 'ایپ کی زبان',
    'ru': 'Язык приложения',
  };

  static const Map<String, String> _systemLanguage = {
    'tr': 'Telefon dilini kullan',
    'en': 'Use phone language',
    'ar': 'استخدام لغة الهاتف',
    'fr': 'Utiliser la langue du téléphone',
    'de': 'Telefonsprache verwenden',
    'es': 'Usar idioma del teléfono',
    'id': 'Gunakan bahasa ponsel',
    'ms': 'Gunakan bahasa telefon',
    'ur': 'فون کی زبان استعمال کریں',
    'ru': 'Использовать язык телефона',
  };

  static const Map<String, String> _languageInfo = {
    'tr': 'Değişiklik anında uygulanır.',
    'en': 'The change is applied immediately.',
    'ar': 'يتم تطبيق التغيير فورًا.',
    'fr': 'Le changement est appliqué immédiatement.',
    'de': 'Die Änderung wird sofort angewendet.',
    'es': 'El cambio se aplica inmediatamente.',
    'id': 'Perubahan diterapkan langsung.',
    'ms': 'Perubahan digunakan serta-merta.',
    'ur': 'تبدیلی فوراً لاگو ہو جاتی ہے۔',
    'ru': 'Изменение применяется сразу.',
  };

  static const List<(String, String)> _languages = [
    ('tr', 'Türkçe'),
    ('en', 'English'),
    ('ar', 'العربية'),
    ('fr', 'Français'),
    ('de', 'Deutsch'),
    ('es', 'Español'),
    ('id', 'Bahasa Indonesia'),
    ('ms', 'Bahasa Melayu'),
    ('ur', 'اردو'),
    ('ru', 'Русский'),
  ];

  String _text(BuildContext context, Map<String, String> values) {
    return AppLocalization.text(context, values);
  }

  @override
  Widget build(BuildContext context) => Appearance(builder: _settings);
  Widget _settings(BuildContext context) {
    final tr = Localizations.localeOf(context).languageCode == 'tr';
    final selectedCode = AppLocaleController.instance.locale?.languageCode;
    final isRtl = AppLocalization.isRtl(context);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_text(context, _titles)),
          actions: [
            TextButton(
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
              onPressed: () {
                ads.transition(context, () {
                  if (context.mounted &&
                      ModalRoute.isCurrentOf(context) == true) {
                    Navigator.of(context).pop();
                  }
                });
              },
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
          children: [
            Text(
              tr ? 'Görünüm' : 'Appearance',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            RadioGroup<ThemeMode>(
              groupValue: ThemeChoice.instance.value,
              onChanged: (mode) {
                if (mode != null) ThemeChoice.instance.choose(mode);
              },
              child: Column(
                children: [
                  for (final row in [
                    (
                      ThemeMode.dark,
                      Icons.dark_mode_outlined,
                      tr ? 'Koyu Tema' : 'Dark theme',
                    ),
                    (
                      ThemeMode.light,
                      Icons.light_mode_outlined,
                      tr ? 'Açık Tema' : 'Light theme',
                    ),
                    (
                      ThemeMode.system,
                      Icons.phone_android,
                      tr ? 'Sistem Teması' : 'System theme',
                    ),
                  ])
                    RadioListTile<ThemeMode>(
                      value: row.$1,
                      secondary: Icon(row.$2),
                      title: Text(row.$3),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.goldDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.language_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 34,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _text(context, _language),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _text(context, _languageInfo),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.policy_outlined),
              trailing: const Icon(Icons.open_in_new),
              title: Text(
                _text(context, const {
                  'tr': 'Gizlilik politikası',
                  'en': 'Privacy policy',
                  'ar': 'سياسة الخصوصية',
                  'de': 'Datenschutz',
                  'es': 'Política de privacidad',
                  'fr': 'Politique de confidentialité',
                  'id': 'Kebijakan privasi',
                  'ms': 'Dasar privasi',
                  'ru': 'Политика конфиденциальности',
                  'ur': 'رازداری کی پالیسی',
                }),
              ),
              onTap: () async {
                const url =
                    'https://ozgurkirtag.github.io/muslim_one/privacy-policy.html';
                try {
                  if (await launchUrl(
                    Uri.parse(url),
                    mode: LaunchMode.externalApplication,
                  )) {
                    return;
                  }
                } catch (_) {
                  /* Offer the address when no browser is available. */
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: SelectableText(url)));
                }
              },
            ),
            ValueListenableBuilder(
              valueListenable: ads.privacyRequired,
              builder: (context, required, child) => required
                  ? ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: Text(
                        _text(context, const {
                          'tr': 'Reklam gizlilik seçenekleri',
                          'en': 'Ad privacy options',
                          'de': 'Datenschutz für Werbung',
                          'ar': 'خصوصية الإعلانات',
                          'fr': 'Confidentialité des annonces',
                          'es': 'Privacidad de anuncios',
                          'ms': 'Privasi iklan',
                          'id': 'Privasi iklan',
                          'ur': 'اشتہار کی رازداری',
                          'ru': 'Конфиденциальность рекламы',
                        }),
                      ),
                      onTap: ads.privacy,
                    )
                  : const SizedBox.shrink(),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('GeoNames · CC BY 4.0'),
              subtitle: const Text('IANA · timezone · AlAdhan'),
              onTap: () async {
                final info = await rootBundle.loadString('assets/cities.txt');
                if (!context.mounted) return;
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('GeoNames · IANA'),
                    content: SingleChildScrollView(child: SelectableText(info)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          MaterialLocalizations.of(ctx).closeButtonLabel,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.analytics_outlined),
              title: Text(
                Localizations.localeOf(context).languageCode == 'tr'
                    ? 'Geçiş reklamı durumu'
                    : 'Interstitial status',
              ),
              onTap: () => showDialog<void>(
                context: context,
                builder: (c) => AlertDialog(
                  scrollable: true,
                  title: const Text('AdMob · 120 s · 3'),
                  content: Text(
                    ads.events.isEmpty ? '—' : ads.events.reversed.join('\n'),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(MaterialLocalizations.of(c).closeButtonLabel),
                    ),
                  ],
                ),
              ),
            ),
            RadioGroup<String?>(
              groupValue: selectedCode,
              onChanged: (value) {
                AppLocaleController.instance.setLocale(value);
              },
              child: Column(
                children: [
                  _LanguageTile(
                    value: null,
                    title: _text(context, _systemLanguage),
                    icon: Icons.phone_android_rounded,
                  ),
                  const SizedBox(height: 10),
                  ..._languages.map(
                    (language) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LanguageTile(
                        value: language.$1,
                        title: language.$2,
                        icon: Icons.translate_rounded,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.value,
    required this.title,
    required this.icon,
  });

  final String? value;
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Ink(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.goldDark.withValues(alpha: 0.72)),
      ),
      child: RadioListTile<String?>(
        value: value,
        activeColor: Theme.of(context).colorScheme.primary,
        secondary: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

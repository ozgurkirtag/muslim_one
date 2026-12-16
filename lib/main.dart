import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'widgets/ad_policy.dart';
import 'widgets/banner_ad_widget.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StarterApp());
  WidgetsBinding.instance.addPostFrameCallback((_) => ads.initialize());
}

const appName = 'Kirtag Starter';

class StarterApp extends StatelessWidget {
  const StarterApp({super.key, this.language, this.preview = false});
  final String? language;
  final bool preview;
  ThemeData theme(Brightness b) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xff267b72),
      brightness: b,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: 'Roboto',
      cardTheme: CardThemeData(
        elevation: 0,
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(24),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    supportedLocales: const [Locale('en'), Locale('tr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    locale: language == null ? null : Locale(language!),
    home: Screen(settings: preview),
  );
}

class Screen extends StatelessWidget {
  const Screen({super.key, this.settings = false});
  final bool settings;
  @override
  Widget build(BuildContext context) {
    final tr = Localizations.localeOf(context).languageCode == 'tr';
    final label = tr ? 'Ayarlar' : 'Settings';
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(settings ? label : appName)),
      bottomNavigationBar: settings ? null : const BannerAdWidget(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      settings ? Icons.shield_outlined : Icons.layers_rounded,
                      color: colors.primary,
                      size: 48,
                    ),
                    const SizedBox(height: 28),
                    Text(
                      settings
                          ? label
                          : tr
                          ? 'Hoş geldiniz'
                          : 'Welcome',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      settings
                          ? (tr
                                ? 'Gizlilik ve tercihler'
                                : 'Privacy & preferences')
                          : (tr
                                ? 'Başlamak için tercihlerinizi seçin.'
                                : 'Choose your preferences to get started.'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (!settings)
              FilledButton.icon(
                onPressed: () {
                  ads.enterSettings();
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const Screen(settings: true),
                    ),
                  );
                },
                icon: const Icon(Icons.tune),
                label: Text(label),
              ),
            if (settings) ...[
              ValueListenableBuilder(
                valueListenable: ads.privacyRequired,
                builder: (ctx, required, child) => required
                    ? ListTile(
                        title: Text(
                          tr ? 'Reklam tercihleri' : 'Ad privacy options',
                        ),
                        onTap: ads.privacy,
                      )
                    : const SizedBox.shrink(),
              ),
              ListTile(
                title: Text(tr ? 'Gizlilik politikası' : 'Privacy policy'),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => const AlertDialog(
                    scrollable: true,
                    content: SelectableText('PRIVACY_NOTICE'),
                  ),
                ),
              ),
              ExpansionTile(
                title: Text(tr ? 'Oturum tanısı' : 'Session diagnostics'),
                children: [
                  Text(
                    'Banner · $bannerRequests / $bannerImpressions / $bannerFailures',
                  ),
                  Text(ads.events.join('\n')),
                ],
              ),
              FilledButton(
                onPressed: () => ads.finishSettings(() {
                  if (context.mounted &&
                      ModalRoute.isCurrentOf(context) == true) {
                    Navigator.maybePop(context);
                  }
                }),
                child: Text(tr ? 'Tamam' : 'Done'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

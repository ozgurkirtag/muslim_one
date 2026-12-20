import 'daily.dart';
import '../calendar/calendar_screen.dart';
import '../../widgets/ad_policy.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/localization/app_localization.dart';
import '../../core/routes/app_routes.dart';

import '../../widgets/banner_ad_widget.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _text(BuildContext context, Map<String, String> values) {
    return AppLocalization.text(context, values);
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = AppLocalization.isRtl(context);

    final features = [
      _HomeFeature(
        id: 'tasbih',
        title: _text(context, const {
          'tr': 'Dijital Zikirmatik',
          'en': 'Digital Tasbih',
          'ar': 'المسبحة الرقمية',
          'fr': 'Tasbih numérique',
          'de': 'Digitaler Tasbih',
          'es': 'Tasbih digital',
          'id': 'Tasbih Digital',
          'ms': 'Tasbih Digital',
          'ur': 'ڈیجیٹل تسبیح',
          'ru': 'Цифровой тасбих',
        }),
        subtitle: _text(context, const {
          'tr': 'Zikirlerini kolayca say',
          'en': 'Count your dhikr with ease',
          'ar': 'احسب أذكارك بسهولة',
          'fr': 'Comptez facilement vos dhikrs',
          'de': 'Zähle deinen Dhikr ganz einfach',
          'es': 'Cuenta tu dhikr fácilmente',
          'id': 'Hitung zikir dengan mudah',
          'ms': 'Kira zikir dengan mudah',
          'ur': 'اپنا ذکر آسانی سے شمار کریں',
          'ru': 'Легко считайте свой зикр',
        }),
        icon: Icons.touch_app_rounded,
      ),
      _HomeFeature(
        id: 'recite',
        title: _text(context, AppLocalization.pageTitle),
        subtitle: _text(context, const {
          'tr': 'İhtiyacına uygun zikir programını bul',
          'en': 'Find a dhikr program for your need',
          'ar': 'اعثر على ذكر يناسب حاجتك',
          'fr': 'Trouvez un dhikr adapté à votre besoin',
          'de': 'Finde einen passenden Dhikr',
          'es': 'Encuentra un dhikr para tu necesidad',
          'id': 'Temukan zikir sesuai kebutuhanmu',
          'ms': 'Cari zikir yang sesuai dengan keperluan anda',
          'ur': 'اپنی ضرورت کے مطابق ذکر تلاش کریں',
          'ru': 'Найдите зикр для своей ситуации',
        }),
        icon: Icons.favorite_rounded,
      ),
      _HomeFeature(
        id: 'prayer',
        title: _text(context, const {
          'tr': 'Namaz Vakitleri',
          'en': 'Prayer Times',
          'ar': 'مواقيت الصلاة',
          'fr': 'Horaires de prière',
          'de': 'Gebetszeiten',
          'es': 'Horarios de oración',
          'id': 'Waktu Salat',
          'ms': 'Waktu Solat',
          'ur': 'نماز کے اوقات',
          'ru': 'Время молитв',
        }),
        subtitle: _text(context, const {
          'tr': 'Dünyanın her yerinde namaz vakitleri',
          'en': 'Prayer times anywhere in the world',
          'ar': 'مواقيت الصلاة في جميع أنحاء العالم',
          'fr': 'Horaires de prière partout dans le monde',
          'de': 'Gebetszeiten überall auf der Welt',
          'es': 'Horarios de oración en todo el mundo',
          'id': 'Waktu salat di seluruh dunia',
          'ms': 'Waktu solat di seluruh dunia',
          'ur': 'دنیا بھر میں نماز کے اوقات',
          'ru': 'Время молитв в любой точке мира',
        }),
        icon: Icons.schedule_rounded,
      ),
      _HomeFeature(
        id: 'qibla',
        title: _text(context, const {
          'tr': 'Kıble Bulucu',
          'en': 'Qibla Finder',
          'ar': 'محدد القبلة',
          'fr': 'Direction de la Qibla',
          'de': 'Qibla-Finder',
          'es': 'Buscador de Qibla',
          'id': 'Penunjuk Kiblat',
          'ms': 'Penentu Kiblat',
          'ur': 'قبلہ نما',
          'ru': 'Определение Киблы',
        }),
        subtitle: _text(context, const {
          'tr': 'Kâbe yönünü bul',
          'en': 'Find the direction of the Kaaba',
          'ar': 'اعثر على اتجاه الكعبة',
          'fr': 'Trouvez la direction de la Kaaba',
          'de': 'Finde die Richtung der Kaaba',
          'es': 'Encuentra la dirección de la Kaaba',
          'id': 'Temukan arah Ka’bah',
          'ms': 'Cari arah Kaabah',
          'ur': 'کعبہ کی سمت معلوم کریں',
          'ru': 'Найдите направление на Каабу',
        }),
        icon: Icons.explore_rounded,
      ),
      _HomeFeature(
        id: 'asma',
        title: _text(context, const {
          'tr': 'Esmaül Hüsna',
          'en': 'Asma ul Husna',
          'ar': 'أسماء الله الحسنى',
          'fr': 'Les beaux noms d’Allah',
          'de': 'Allahs schönste Namen',
          'es': 'Los bellos nombres de Allah',
          'id': 'Asmaul Husna',
          'ms': 'Asmaul Husna',
          'ur': 'اسمائے حسنیٰ',
          'ru': 'Прекрасные имена Аллаха',
        }),
        subtitle: _text(context, const {
          'tr': 'Allah’ın 99 güzel ismini keşfet',
          'en': 'Discover the 99 names of Allah',
          'ar': 'تعرّف على أسماء الله الحسنى',
          'fr': 'Découvrez les 99 noms d’Allah',
          'de': 'Entdecke die 99 Namen Allahs',
          'es': 'Descubre los 99 nombres de Allah',
          'id': 'Pelajari 99 nama Allah',
          'ms': 'Kenali 99 nama Allah',
          'ur': 'اللہ کے 99 خوبصورت نام جانیے',
          'ru': 'Откройте 99 имён Аллаха',
        }),
        icon: Icons.auto_awesome_rounded,
      ),
      _HomeFeature(
        id: 'daily',
        title: _text(context, const {
          'tr': 'Günlük Zikir',
          'en': 'Daily Dhikr',
          'ar': 'الذكر اليومي',
          'fr': 'Dhikr quotidien',
          'de': 'Täglicher Dhikr',
          'es': 'Dhikr diario',
          'id': 'Zikir Harian',
          'ms': 'Zikir Harian',
          'ur': 'روزانہ ذکر',
          'ru': 'Ежедневный зикр',
        }),
        subtitle: _text(context, const {
          'tr': 'Bugün için anlamlı bir hatırlatma',
          'en': 'A meaningful reminder for today',
          'ar': 'تذكير روحاني لهذا اليوم',
          'fr': 'Un rappel spirituel pour aujourd’hui',
          'de': 'Eine spirituelle Erinnerung für heute',
          'es': 'Un recordatorio espiritual para hoy',
          'id': 'Pengingat bermakna untuk hari ini',
          'ms': 'Peringatan bermakna untuk hari ini',
          'ur': 'آج کے لیے ایک بامعنی یاد دہانی',
          'ru': 'Духовное напоминание на сегодня',
        }),
        icon: Icons.menu_book_rounded,
      ),
      _HomeFeature(
        id: 'settings',
        title: _text(context, const {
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
        subtitle: _text(context, const {
          'tr': 'Dil, ses ve tercihler',
          'en': 'Language, sound and preferences',
          'ar': 'اللغة والصوت والتفضيلات',
          'fr': 'Langue, son et préférences',
          'de': 'Sprache, Ton und Einstellungen',
          'es': 'Idioma, sonido y preferencias',
          'id': 'Bahasa, suara, dan preferensi',
          'ms': 'Bahasa, bunyi dan pilihan',
          'ur': 'زبان، آواز اور ترجیحات',
          'ru': 'Язык, звук и предпочтения',
        }),
        icon: Icons.settings_rounded,
      ),
    ];

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        bottomNavigationBar: const SafeArea(
          bottom: false,
          top: false,
          child: BannerAdWidget(),
        ),
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: DailyPanel()),
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                sliver: SliverToBoxAdapter(child: CalendarLink()),
              ),
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 22, 20, 12),
                sliver: SliverToBoxAdapter(child: _HomeGreetingCard()),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                sliver: SliverList.separated(
                  itemCount: features.length,
                  itemBuilder: (context, index) {
                    return _FeatureCard(feature: features[index]);
                  },
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeGreetingCard extends StatelessWidget {
  const _HomeGreetingCard();

  String _text(BuildContext context, Map<String, String> values) {
    return AppLocalization.text(context, values);
  }

  @override
  Widget build(BuildContext context) {
    final greeting = _text(context, const {
      'tr': 'Selamün Aleyküm',
      'en': 'Assalamu Alaikum',
      'ar': 'السلام عليكم',
      'fr': 'Assalamu Alaikum',
      'de': 'Assalamu Alaikum',
      'es': 'Assalamu Alaikum',
      'id': 'Assalamu Alaikum',
      'ms': 'Assalamualaikum',
      'ur': 'السلام علیکم',
      'ru': 'Ассаляму алейкум',
    });

    final message = _text(context, const {
      'tr': 'Allah ibadetlerinizi kabul etsin.',
      'en': 'May Allah accept your worship.',
      'ar': 'تقبل الله طاعاتكم',
      'fr': 'Qu’Allah accepte vos adorations.',
      'de': 'Möge Allah deine Gebete annehmen.',
      'es': 'Que Allah acepte tus actos de adoración.',
      'id': 'Semoga Allah menerima ibadahmu.',
      'ms': 'Semoga Allah menerima ibadah anda.',
      'ur': 'اللہ آپ کی عبادات قبول فرمائے۔',
      'ru': 'Пусть Аллах примет ваше поклонение.',
    });

    final prayerTimes = _text(context, const {
      'tr': 'Namaz Vakitleri',
      'en': 'Prayer Times',
      'ar': 'مواقيت الصلاة',
      'fr': 'Horaires de prière',
      'de': 'Gebetszeiten',
      'es': 'Horarios de oración',
      'id': 'Waktu Salat',
      'ms': 'Waktu Solat',
      'ur': 'نماز کے اوقات',
      'ru': 'Время молитв',
    });

    final action = _text(context, const {
      'tr': 'Bugünün namaz vakitlerini görüntüle',
      'en': 'View today’s prayer times',
      'ar': 'عرض مواقيت الصلاة لليوم',
      'fr': 'Voir les horaires de prière du jour',
      'de': 'Heutige Gebetszeiten anzeigen',
      'es': 'Ver los horarios de oración de hoy',
      'id': 'Lihat waktu salat hari ini',
      'ms': 'Lihat waktu solat hari ini',
      'ur': 'آج کے نماز کے اوقات دیکھیں',
      'ru': 'Посмотреть время молитв на сегодня',
    });

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.prayerTimes),
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.surfaceSoft, AppColors.surface],
            ),
            border: Border.all(color: AppColors.goldDark),
          ),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.background,
                  border: Border.all(color: AppColors.gold, width: 1.4),
                ),
                child: const Icon(
                  Icons.nightlight_round,
                  color: AppColors.goldLight,
                  size: 34,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                greeting,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 19),
              Container(
                height: 1,
                color: AppColors.goldDark.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.goldDark),
                    ),
                    child: const Icon(
                      Icons.schedule_rounded,
                      color: AppColors.goldLight,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          prayerTimes,
                          style: const TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          action,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.gold,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.feature});

  final _HomeFeature feature;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          switch (feature.id) {
            case 'tasbih':
              Navigator.of(context).pushNamed(AppRoutes.digitalTasbih);
            case 'recite':
              Navigator.of(context).pushNamed(AppRoutes.recitePrograms);
            case 'prayer':
              Navigator.of(context).pushNamed(AppRoutes.prayerTimes);
            case 'qibla':
              Navigator.of(context).pushNamed(AppRoutes.qibla);
            case 'asma':
              Navigator.of(context).pushNamed(AppRoutes.asmaNames);
            case 'daily':
              Navigator.of(context).pushNamed(AppRoutes.dailyDhikr);
            case 'settings':
              ads.enterSettings();
              Navigator.of(context).pushNamed(AppRoutes.settings);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.goldDark),
                ),
                child: Icon(feature.icon, color: AppColors.goldLight, size: 27),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feature.title,
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      feature.subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.chevron_right_rounded, color: AppColors.gold),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeFeature {
  const _HomeFeature({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
}

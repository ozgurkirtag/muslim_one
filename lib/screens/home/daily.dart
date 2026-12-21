import '../../widgets/ad_policy.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/routes/app_routes.dart';
import '../calendar/reminders.dart';
import '../calendar/almanac.dart';
import 'cards.dart';
import 'progress.dart';
import 'prayer_header.dart';
import 'tiles.dart';
import '../../core/localization/app_localization.dart';
import '../calendar/calendar_screen.dart';
import 'package:timezone/timezone.dart' as tz;

class DailyPanel extends StatefulWidget {
  const DailyPanel({super.key});
  @override
  State<DailyPanel> createState() => _DailyPanelState();
}

class _DailyPanelState extends State<DailyPanel> with WidgetsBindingObserver {
  SharedPreferences? prefs;
  String lang = '';
  String t(String a, String b, String c) => wording(lang, a, b, c);
  DateTime now = DateTime.now();
  Timer? midnight;
  int index = 0;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    progressVersion.addListener(changed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = Localizations.localeOf(context).languageCode;
    if (lang != code) {
      lang = code;
      load();
    }
  }

  void changed() {
    if (mounted) setState(() => now = DateTime.now());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    if (!mounted) return;
    prefs = p;
    changed();
    midnight?.cancel();
    midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      load,
    );
    if (p.getString('panelLang') != lang) await p.setString('panelLang', lang);
    unawaited(refreshCounter());
    unawaited(updatePrayerWidget(p));
  }

  @override
  void dispose() {
    progressVersion.removeListener(changed);
    midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> goal() async {
    final p = prefs!;
    int? input;
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, local) => AlertDialog(
          title: Text(
            t('Günlük zikir hedefi', 'Daily dhikr goal', 'Target zikir harian'),
          ),
          content: TextField(
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 5,
            decoration: InputDecoration(
              hintText: '${p.getInt('dayGoal') ?? 33}',
            ),
            onChanged: (v) => local(() => input = int.tryParse(v)),
          ),
          actions: [
            TextButton(
              onPressed: (input ?? 0) > 0
                  ? () => Navigator.pop(ctx, input)
                  : null,
              child: Text(t('Kaydet', 'Save', 'Simpan')),
            ),
          ],
        ),
      ),
    );
    if (n != null) {
      await p.setInt('dayGoal', n);
      changed();
      await refreshCounter();
    }
  }

  TimeOfDay timeFor(String key) {
    final n = reminderMinutes(prefs!, key);
    return TimeOfDay(hour: n ~/ 60, minute: n % 60);
  }

  Future<void> chooseTime(String key) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: timeFor(key),
    );
    if (picked == null || !mounted || saving) return;
    final p = prefs!;
    final old = reminderMinutes(p, key);
    setState(() => saving = true);
    try {
      final saved = await p.setInt(
        '${key}Minutes',
        picked.hour * 60 + picked.minute,
      );
      if (!saved || (p.getBool(key) == true && !await refreshReminders())) {
        await p.setInt('${key}Minutes', old);
        await refreshReminders();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                t(
                  'Saat kaydedilemedi. Bildirim iznini kontrol edin.',
                  'Could not save time. Check notification permission.',
                  'Gagal menyimpan waktu. Periksa izin notifikasi.',
                ),
              ),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> toggle(String key, bool value) async {
    final p = prefs!;
    setState(() => saving = true);
    await p.setString(
      'dailyReminderText',
      t(
        'Günlük zikrin için bir an ayır.',
        'Take a moment for dhikr.',
        'Luangkan waktu untuk berzikir.',
      ),
    );
    await p.setBool(key, value);
    if (!await refreshReminders(request: value)) {
      await p.setBool(key, false);
      await refreshReminders();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                'Bildirim iznini ve ayarlarını kontrol edin.',
                'Check notification permissions.',
                'Periksa izin notifikasi.',
              ),
            ),
          ),
        );
      }
    }
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = prefs;
    if (p == null) return const SizedBox.shrink();
    final entries = readings(now, lang);
    final item = entries[index];
    final values = week(p, now);
    final target = p.getInt('dayGoal') ?? 33;
    final count = p.getInt('digital_tasbih_count') ?? 0;
    final name = p.getString('digital_tasbih_dhikr_name') ?? 'SubhanAllah';
    final goalTitle = t('Günlük hedef', 'Daily goal', 'Target harian');
    final total = values.reduce((a, b) => a + b);
    void gallery() => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => Gallery(entries, lang, index)),
    );
    final tasbihTitle = AppLocalization.text(context, const {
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
    });
    final qiblaTitle = AppLocalization.text(context, const {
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
    });
    final asmaTitle = AppLocalization.text(context, const {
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
    });
    final dailyTitle = AppLocalization.text(context, const {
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
    });
    final reciteTitle = AppLocalization.text(
      context,
      AppLocalization.pageTitle,
    );
    final tr = lang == 'tr';
    final zone = tz.getLocation(selectedCity(p).zone);
    final hijri = Hijri.at(tz.TZDateTime.now(zone), correction(p)).label(tr);
    void route(String path) => ads.transition(context, () async {
      await Navigator.pushNamed(context, path);
      if (mounted) await load();
    });

    void calendar(bool hijri) => ads.transition(context, () async {
      final theme = Theme.of(context);
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => Theme(
            data: theme,
            child: CalendarScreen(calendar: hijri),
          ),
        ),
      );
      if (mounted) await load();
    });

    void detail(String title, WidgetBuilder child) =>
        ads.transition(context, () {
          final theme = Theme.of(context);
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => Theme(
                data: theme,
                child: Scaffold(
                  appBar: AppBar(
                    title: Text(title),
                    toolbarHeight: MediaQuery.textScalerOf(context).scale(64),
                  ),
                  body: SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [Builder(builder: child)],
                    ),
                  ),
                ),
              ),
            ),
          );
        });

    final remindersTitle = t('Hatırlatmalar', 'Reminders', 'Pengingat');
    final widgetTitle = t('Widget’lar', 'Widgets', 'Widget');
    final weekly = t('Haftalık özet', 'Weekly summary', 'Ringkasan mingguan');
    final prayers = t('Dualar', 'Duas', 'Doa');
    final sharing = t('Paylaşım kartları', 'Share cards', 'Kartu berbagi');
    final active = values.where((n) => n > 0).length;
    final summary = '$active / 7 ${t("gün", "days", "hari")}';
    final countLabel = '$total ${t("zikir", "dhikr", "zikir")}';
    final small = TextStyle(color: muted(context), fontSize: 16);
    void showWeek() => detail(
      weekly,
      (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$countLabel  ·  $summary',
            style: TextStyle(
              color: accent(c),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          for (int i = 0; i < 7; i++)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          MaterialLocalizations.of(
                            c,
                          ).formatShortMonthDay(plus(now, i - 6)),
                          style: const TextStyle(fontSize: 17),
                        ),
                      ),
                      Text(
                        '${values[i]}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value:
                        values[i] /
                        values.fold<int>(1, (a, b) => a > b ? a : b),
                    borderRadius: BorderRadius.circular(6),
                    minHeight: 9,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    void showReminders() => detail(
      remindersTitle,
      (c) => StatefulBuilder(
        builder: (ctx, refresh) {
          Future<void> update(Future<void> work) async {
            refresh(() {});
            await work;
            if (ctx.mounted) refresh(() {});
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final k in ['morning', 'evening']) ...[
                Panel(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          k == 'morning'
                              ? t('Sabah', 'Morning', 'Pagi')
                              : t('Akşam', 'Evening', 'Malam'),
                        ),
                        value: p.getBool(k) ?? false,
                        onChanged: saving ? null : (v) => update(toggle(k, v)),
                      ),
                      OutlinedButton.icon(
                        key: ValueKey('time-$k'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 52),
                        ),
                        onPressed: saving ? null : () => update(chooseTime(k)),
                        icon: const Icon(Icons.schedule),
                        label: Text(
                          timeFor(k).format(ctx),
                          style: const TextStyle(fontSize: 19),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                t(
                  'Saatler telefonun yerel saatine göredir. Bildirimler kısa süre gecikebilir.',
                  'Times follow your device clock. Delivery may be delayed.',
                  'Waktu mengikuti perangkat. Notifikasi dapat terlambat.',
                ),
                style: small,
              ),
            ],
          );
        },
      ),
    );
    void duas() => detail(
      prayers,
      (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < 3; i++)
            Builder(
              builder: (_) {
                final dua = readings(plus(now, i), lang)[1];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dua.body,
                          style: const TextStyle(fontSize: 20, height: 1.5),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          dua.source,
                          style: TextStyle(fontSize: 16, color: accent(c)),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
    final clockTitle = t('Namaz vakitleri', 'Prayer times', 'Waktu Salat');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: clockTitle,
          button: true,
          child: PrayerHeader(p, () => route(AppRoutes.prayerTimes)),
        ),
        if (count > 0) ...[
          const SizedBox(height: 14),
          Panel(
            featured: true,
            tap: () => route(AppRoutes.digitalTasbih),
            Row(
              children: [
                Icon(
                  Icons.play_circle_fill_rounded,
                  color: accent(context),
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t(
                          'Kaldığın yerden devam et',
                          'Continue where you left off',
                          'Lanjutkan',
                        ),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: ink(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(name, style: small),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 72),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$count',
                      style: TextStyle(
                        color: accent(context),
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        section(context, t('İbadet', 'Worship', 'Ibadah')),
        Pair(
          Tile(
            tr ? 'Zikirmatik' : tasbihTitle,
            Icons.touch_app_outlined,
            () => route(AppRoutes.digitalTasbih),
          ),
          Tile(
            qiblaTitle,
            Icons.explore_outlined,
            () => route(AppRoutes.qibla),
            green: true,
          ),
        ),
        Pair(
          Tile(
            asmaTitle,
            Icons.auto_awesome_outlined,
            () => route(AppRoutes.asmaNames),
            green: true,
          ),
          Tile(prayers, Icons.volunteer_activism_outlined, duas),
        ),
        Pair(
          Tile(
            tr ? 'Bugün Ne Okumalıyım?' : reciteTitle,
            Icons.menu_book_rounded,
            () => route(AppRoutes.recitePrograms),
          ),
          Tile(
            dailyTitle,
            Icons.wb_sunny_outlined,
            () => route(AppRoutes.dailyDhikr),
            green: true,
          ),
        ),
        Pair(
          Tile(
            t('Ramazan İmsakiyesi', 'Ramadan timetable', 'Jadwal Ramadan'),
            Icons.nights_stay_outlined,
            () => calendar(false),
            green: true,
          ),
          Tile(
            t('Hicri Takvim', 'Hijri calendar', 'Kalender Hijriah'),
            Icons.calendar_month_outlined,
            () => calendar(true),
            detail: Text(hijri, style: small),
          ),
        ),
        section(
          context,
          t('Günün seçkisi', 'Today’s reading', 'Bacaan hari ini'),
        ),
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: tr ? 'Önceki' : 'Previous',
                    onPressed: () => setState(() => index = (index + 3) % 4),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      item.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: accent(context),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: tr ? 'Sonraki' : 'Next',
                    onPressed: () => setState(() => index = (index + 1) % 4),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item.body.trim(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  height: 1.55,
                  fontFamilyFallback: const [
                    "Noto Naskh Arabic",
                    "Noto Sans Arabic",
                  ],
                  color: ink(context),
                ),
              ),
              const SizedBox(height: 16),
              Text(item.source, textAlign: TextAlign.center, style: small),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: gallery,
                icon: const Icon(Icons.ios_share),
                label: Text(t('Paylaş', 'Share', 'Bagikan')),
              ),
            ],
          ),
        ),
        section(context, t('Zikir takibim', 'My progress', 'Progres saya')),
        Pair(
          Tile(
            goalTitle,
            Icons.flag_outlined,
            goal,
            detail: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${values.last} / $target', style: small),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: target > 0 ? (values.last / target).clamp(0, 1) : 0,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(5),
                ),
              ],
            ),
          ),
          Tile(
            weekly,
            Icons.bar_chart_rounded,
            showWeek,
            green: true,
            detail: Text('$countLabel\n$summary', style: small),
          ),
        ),
        Panel(
          tap: showReminders,
          Row(
            children: [
              Icon(
                Icons.notifications_none_rounded,
                color: accent(context),
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  remindersTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
        section(context, t('Araçlar', 'Tools', 'Alat')),
        Pair(
          Tile(
            widgetTitle,
            Icons.widgets_outlined,
            () => detail(widgetTitle, (_) => WidgetGuide(tr)),
            green: true,
          ),
          Tile(
            sharing,
            Icons.collections_outlined,
            () => ads.transition(context, gallery),
          ),
        ),
      ],
    );
  }
}

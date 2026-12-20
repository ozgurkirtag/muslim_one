import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/routes/app_routes.dart';
import '../calendar/reminders.dart';
import '../calendar/almanac.dart';
import 'cards.dart';
import 'progress.dart';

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
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xff526557)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff123934), Color(0xff10191f)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: const Icon(
              Icons.play_circle_outline,
              color: gold,
              size: 34,
            ),
            title: Text(
              count == 0
                  ? t('Zikirmatik', 'Tasbih', 'Tasbih')
                  : t('Devam et', 'Continue', 'Lanjutkan'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Text(
              '$count',
              style: const TextStyle(fontSize: 25, color: gold),
            ),
            onTap: () async {
              await Navigator.pushNamed(context, AppRoutes.digitalTasbih);
              if (mounted) load();
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                InkWell(
                  onTap: goal,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Expanded(child: Text(goalTitle)),
                        Text('${values.last} / $target'),
                        const SizedBox(width: 10),
                        const Icon(Icons.edit_outlined, color: gold, size: 18),
                      ],
                    ),
                  ),
                ),
                LinearProgressIndicator(
                  value: (values.last / target).clamp(0, 1),
                  color: gold,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
          ExpansionTile(
            title: Text(
              t(
                'Son 7 gün ve hatırlatmalar',
                'Last 7 days & reminders',
                '7 hari dan pengingat',
              ),
              style: const TextStyle(fontSize: 14),
            ),
            children: [
              Text(
                '$total · ${t("zikir", "dhikr", "zikir")}   •   ${values.where((n) => n > 0).length}/7 ${t("gün", "days", "hari")}',
                style: const TextStyle(color: gold),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 8,
                ),
                child: Row(
                  children: [
                    for (int i = 0; i < 7; i++)
                      Expanded(
                        child: Column(
                          children: [
                            FittedBox(child: Text('${values[i]}')),
                            Container(
                              height:
                                  4 +
                                  42 *
                                      values[i] /
                                      values.fold<int>(
                                        1,
                                        (a, b) => a > b ? a : b,
                                      ),
                              width: 12,
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              decoration: BoxDecoration(
                                color: values[i] > 0 ? gold : Colors.white24,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            FittedBox(
                              child: Text(
                                MaterialLocalizations.of(
                                  context,
                                ).formatShortMonthDay(plus(now, i - 6)),
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              for (final k in ['morning', 'evening'])
                SwitchListTile(
                  title: Text(
                    k == 'morning'
                        ? t('Sabah', 'Morning', 'Pagi')
                        : t('Akşam', 'Evening', 'Malam'),
                  ),
                  secondary: OutlinedButton.icon(
                    key: ValueKey('time-$k'),
                    onPressed: saving ? null : () => chooseTime(k),
                    icon: const Icon(Icons.schedule, size: 16),
                    label: Text(timeFor(k).format(context)),
                  ),
                  value: p.getBool(k) ?? false,
                  onChanged: saving ? null : (v) => toggle(k, v),
                ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  t(
                    'Telefon saatine göre yaklaşık zamanlar. Widget eklemek için telefonun ana ekranına basılı tutup Widget’lar → Muslim One yolunu izleyin.',
                    'Approximate device times. Long press your home screen, then choose Widgets → Muslim One.',
                    'Waktu mengikuti perangkat. Tekan lama layar utama, lalu pilih Widget → Muslim One.',
                  ),
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ),
            ],
          ),
          const Divider(height: 1, color: Colors.white12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                for (int j = 0; j < 4; j++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(entries[j].title),
                      selected: j == index,
                      onSelected: (_) => setState(() => index = j),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
            child: Text(
              item.body.trim(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, height: 1.55),
            ),
          ),
          Text(
            item.source,
            textAlign: TextAlign.center,
            style: const TextStyle(color: gold, fontSize: 13),
          ),
          TextButton.icon(
            onPressed: gallery,
            icon: const Icon(Icons.ios_share),
            label: Text(
              t(
                'Paylaş · Tüm kartlar',
                'Share · All cards',
                'Bagikan · Semua kartu',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

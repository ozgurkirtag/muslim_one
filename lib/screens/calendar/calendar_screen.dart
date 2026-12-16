import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../prayer_times/place.dart';
import '../prayer_times/prayer_times_screen.dart';
import 'almanac.dart';
import 'reminders.dart';

bool turkish(BuildContext c) => Localizations.localeOf(c).languageCode == 'tr';
String dateLabel(DateTime d) => '${two(d.day)}.${two(d.month)}.${d.year}';

class CalendarLink extends StatefulWidget {
  const CalendarLink({super.key});
  @override
  State<CalendarLink> createState() => _LinkState();
}

class _LinkState extends State<CalendarLink> {
  SharedPreferences? prefs;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => prefs = p);
    });
    timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = turkish(context);
    final p = prefs;
    final now = p == null
        ? DateTime.now()
        : tz.TZDateTime.now(tz.getLocation(selectedCity(p).zone));
    return Card(
      child: ListTile(
        leading: const Icon(Icons.nightlight_round, color: Color(0xffe7c46a)),
        title: Text(
          Hijri.at(now, p == null ? 0 : correction(p)).label(tr),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          tr ? 'İmsakiye ve Hicri takvim' : 'Ramadan & Hijri calendar',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (ctx) {
                final light =
                    MediaQuery.platformBrightnessOf(ctx) == Brightness.light;
                if (!light) return const CalendarScreen();
                return Theme(
                  data: ThemeData(
                    colorScheme: ColorScheme.fromSeed(
                      seedColor: const Color(0xff936900),
                    ),
                    scaffoldBackgroundColor: const Color(0xfffffcf4),
                    cardTheme: const CardThemeData(color: Colors.white),
                  ),
                  child: const CalendarScreen(),
                );
              },
            ),
          );
          if (mounted) setState(() {});
        },
      ),
    );
  }
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, this.clock, this.calendar = false});
  final DateTime Function()? clock;
  final bool calendar;
  @override
  State<CalendarScreen> createState() => _CalendarState();
}

class _CalendarState extends State<CalendarScreen> {
  late SharedPreferences prefs;
  late PrayerCity city;
  late DateTime now, today, month;
  late Hijri h;
  late List<FastDay> table;
  late List<HolyDay> days;
  late int year;
  late bool calendar;
  int shift = 0;
  bool ready = false, busy = false;
  Timer? timer;
  final tick = ValueNotifier<DateTime>(DateTime.now());
  bool get tr => turkish(context);
  String t(String a, String b) => tr ? a : b;
  int get offset => correction(prefs);
  Color get gold => Theme.of(context).colorScheme.primary;
  DateTime readNow() => tz.TZDateTime.from(
    widget.clock?.call() ?? DateTime.now(),
    tz.getLocation(city.zone),
  );
  @override
  void initState() {
    super.initState();
    calendar = widget.calendar;
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      prefs = p;
      setState(() => calculate(reset: true));
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        now = readNow();
        if (civil(now) != today) setState(() => calculate(reset: true));
        tick.value = now;
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    tick.dispose();
    super.dispose();
  }

  void calculate({bool reset = false}) {
    city = selectedCity(prefs);
    now = readNow();
    tick.value = now;
    today = civil(now);
    h = Hijri.at(now, offset);
    if (reset) {
      month = DateTime.utc(today.year, today.month);
      shift = 0;
    }
    year = h.year + (h.month > 9 ? 1 : 0) + shift;
    days = [
      for (int y = h.year - 1; y <= h.year + 2; y++) ...events(y, offset),
    ];
    try {
      table = ramadan(city, year, offset);
    } catch (_) {
      table = [];
    }
    ready = true;
  }

  void notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> save(String key, Object value) async {
    if (busy) return;
    final old = prefs.get(key);
    final ask = options.contains(key) && value == true;
    final language = tr;
    setState(() => busy = true);
    await prefs.setBool('calendarTR', language);
    if (value is int) await prefs.setInt(key, value);
    if (value is bool) await prefs.setBool(key, value);
    if (value is PrayerCity) {
      await prefs.setString(cityKey, jsonEncode(value.toJson()));
    }
    if (!key.startsWith('fast') && !await refreshReminders(request: ask)) {
      if (ask) {
        await prefs.setBool(key, old == true);
        await refreshReminders();
      }
      if (mounted) {
        notice(
          t(
            'Bildirim kurulamadı. Android izinlerini kontrol edin.',
            'Could not schedule. Check notification permissions.',
          ),
        );
      }
    }
    if (mounted) {
      setState(() {
        busy = false;
        calculate(reset: key == cityKey);
      });
    }
  }

  Future<void> choose() async {
    final selected = await showModalBottomSheet<PrayerCity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xff090909),
      builder: (_) => CitySearch(
        title: t('Şehir ara', 'Search city'),
        hint: 'İstanbul, London…',
        initialMessage: t('En az iki harf girin', 'Enter at least two letters'),
        emptyMessage: t('Sonuç yok', 'No results'),
      ),
    );
    if (selected != null && mounted) await save(cityKey, selected);
  }

  String get disclaimer => t(
    'Hesaplanan vakitlerdir. Yerel takvimle doğrulayın. Hilal gözlemine göre günler değişebilir.',
    'Calculated times. Check your local calendar. Moon sightings may change dates.',
  );
  String get source => t(
    '2026–2028 Türkiye ay başlangıçları Diyanet ile karşılaştırıldı. Diğer tarihler takvim hesabıdır.',
    'Month starts for Türkiye checked against Diyanet for 2026–2028. Other dates are projections.',
  );
  Future<void> share() async {
    final text = [
      'Muslim One · ${city.name} · ${tr ? "Ramazan" : "Ramadan"} $year · ${city.zone}',
      t(
        'Gün / İmsak (sahur sonu) / İftar',
        'Date / Fajr (end of suhoor) / Iftar',
      ),
      for (final row in table)
        '${dateLabel(row.date)}   ${hm(row.imsak)}   ${hm(row.iftar)}',
      '${method(city.code).method.name} · ${t("Gün ayarı", "Day offset")} $offset',
      disclaimer,
    ].join('\n');
    try {
      await bridge.invokeMethod<bool>('share', text);
    } catch (_) {
      if (mounted) notice(t('Paylaşım açılamadı', 'Cannot open sharing'));
    }
  }

  Widget card(List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
  Widget headline(String s) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      s,
      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: gold),
    ),
  );
  Widget nav(
    String text,
    void Function(int) change, {
    bool left = true,
    bool right = true,
  }) => Row(
    children: [
      IconButton(
        onPressed: left ? () => change(-1) : null,
        icon: const Icon(Icons.chevron_left),
      ),
      Expanded(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      IconButton(
        onPressed: right ? () => change(1) : null,
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    if (!ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          calendar
              ? t('Hicri takvim', 'Hijri calendar')
              : t('Ramazan imsakiyesi', 'Ramadan timetable'),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (!calendar && table.isNotEmpty)
            IconButton(
              onPressed: share,
              tooltip: t('Paylaş', 'Share'),
              icon: const Icon(Icons.ios_share),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
          children: [
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(t('İmsakiye', 'Ramadan')),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(t('Dini günler', 'Holy days')),
                ),
              ],
              selected: {calendar},
              onSelectionChanged: (s) => setState(() => calendar = s.first),
            ),
            TextButton.icon(
              onPressed: busy ? null : choose,
              icon: const Icon(Icons.location_on_outlined, size: 18),
              label: Text(
                '${city.name} · ${city.zone}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (calendar) ...calendarView() else ...fastView(),
            card([
              headline(t('Hatırlatıcılar', 'Reminders')),
              for (final key in calendar ? ['holy'] : ['sahur', 'iftar']) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    key == 'holy'
                        ? t('Dini günler · 09.00', 'Holy days · 09:00')
                        : key == 'iftar'
                        ? t('İftar', 'Iftar')
                        : t('Sahur', 'Suhoor'),
                  ),
                  value: prefs.getBool(key) == true,
                  onChanged: busy ? null : (v) => save(key, v),
                ),
                if (key != 'holy' && prefs.getBool(key) == true)
                  lead(key == 'sahur'),
              ],
              Text(
                t(
                  'Şehir saatine göre gelecek 370 gün için kurulur. Pil tasarrufu bildirimleri geciktirebilir.',
                  'Scheduled for the next 370 days in city time. Battery saving may delay alerts.',
                ),
              ),
            ]),
            card([
              headline(t('Hicri gün ayarı', 'Hijri day adjustment')),
              nav(
                '${offset > 0 ? "+" : ""}$offset ${t("gün", "days")}',
                (v) => save('hijriOffset', offset + v),
                left: offset > -2 && !busy,
                right: offset < 2 && !busy,
              ),
              Text(source),
              const SizedBox(height: 8),
              Text(disclaimer),
            ]),
          ],
        ),
      ),
    );
  }

  Widget lead(bool dawn) {
    final key = dawn ? 'leadS' : 'leadI';
    return DropdownButton<int>(
      isExpanded: true,
      value: prefs.getInt(key) ?? (dawn ? 45 : 10),
      items: [
        for (final n in (dawn ? [15, 30, 45, 60, 90] : [0, 5, 10, 15, 30]))
          DropdownMenuItem(
            value: n,
            child: Text(
              dawn
                  ? t('İmsaktan $n dk önce', '$n min before Fajr')
                  : n == 0
                  ? t('İftar vaktinde', 'At Iftar')
                  : t('İftardan $n dk önce', '$n min before Iftar'),
            ),
          ),
      ],
      onChanged: busy
          ? null
          : (n) {
              if (n != null) save(key, n);
            },
    );
  }

  List<Widget> fastView() {
    final next = Hijri.start(h.year + (h.month >= 9 ? 1 : 0), 9, offset);
    final distance = next.difference(today).inDays;
    final key = 'fast.$year';
    final checked = (prefs.getStringList(key) ?? []).toSet();
    final track = prefs.getBool('fastTrack') == true;
    return [
      _Sky(
        title: h.month == 9
            ? t('Ramazan’ın ${h.day}. günü', 'Day ${h.day} of Ramadan')
            : t('Ramazan’a $distance gün', '$distance days to Ramadan'),
        subtitle:
            '${dateLabel(next)}  ·  ${t('Sonraki Ramazan', 'Next Ramadan')}',
        child: ValueListenableBuilder<DateTime>(
          valueListenable: tick,
          builder: (context, time, _) => Row(
            children: [
              for (final dawn in [true, false])
                Expanded(child: countdown(dawn, time)),
            ],
          ),
        ),
      ),
      nav(
        '${t("Ramazan", "Ramadan")} $year',
        (n) => setState(() {
          shift += n;
          calculate();
        }),
        left: shift > -2,
        right: shift < 3,
      ),
      card([
        Text(
          t(
            'Sahur imsakla sona erer. İftar akşam vaktidir.',
            'Suhoor ends at Fajr. Iftar begins at Maghrib.',
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${method(city.code).method.name} · ${t("Hesaplama", "Calculated")} · ${t("Gün ayarı", "Day offset")} $offset',
          style: TextStyle(color: gold),
        ),
        if (city.latitude.abs() > 60)
          Text(
            t(
              'Kutup bölgelerinde en yakın uygun enlem kullanılır.',
              'Polar fallback uses the nearest suitable latitude.',
            ),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(t('Oruç takibi', 'Fast tracker')),
          subtitle: track ? Text('${checked.length} / ${table.length}') : null,
          value: track,
          onChanged: busy ? null : (v) => save('fastTrack', v),
        ),
        if (table.isEmpty) Text(t('Vakit hesaplanamadı', 'Times unavailable')),
        if (table.isNotEmpty) ...[
          line(
            t('Tarih', 'Date'),
            t('İmsak', 'Fajr'),
            t('İftar', 'Iftar'),
            false,
            null,
            track,
          ),
          for (final row in table)
            line(
              '${two(row.date.day)}.${two(row.date.month)}',
              hm(row.imsak),
              hm(row.iftar),
              row.date == today,
              track
                  ? Checkbox(
                      value: checked.contains(dateLabel(row.date)),
                      onChanged: row.date.isAfter(today)
                          ? null
                          : (v) async {
                              final id = dateLabel(row.date);
                              if (v == true) {
                                checked.add(id);
                              } else {
                                checked.remove(id);
                              }
                              await prefs.setStringList(key, checked.toList());
                              if (mounted) setState(() {});
                            },
                    )
                  : null,
              track,
            ),
          if (checked.isNotEmpty)
            TextButton(
              onPressed: () async {
                await prefs.remove(key);
                if (mounted) setState(() {});
              },
              child: Text(t('Bu ayın kaydını temizle', 'Clear this month')),
            ),
        ],
      ]),
      card([
        headline(t('Sahur duası', 'Suhoor prayer')),
        Text(
          t(
            'Allah’ım, niyetimi kabul et. Bugünkü orucumu kolaylaştır, soframıza bereket ver.',
            'O Allah, accept my intention, ease my fast today and bless our meal.',
          ),
        ),
        const Divider(height: 28),
        headline(t('İftar duası', 'Iftar prayer')),
        Text(
          t(
            'Allah’ım, senin rızan için oruç tuttum. Verdiğin rızıkla orucumu açıyorum. Kabul eyle.',
            'O Allah, I fasted for Your sake and break my fast with Your provision. Accept it from me.',
          ),
        ),
      ]),
    ];
  }

  Widget countdown(bool dawn, DateTime time) {
    final target = nextTime(table, time, dawn);
    final date = target == null ? '—' : dateLabel(target);
    return Column(
      children: [
        Text(
          dawn ? t('İmsaka', 'Until Fajr') : t('İftara', 'Until Iftar'),
          style: const TextStyle(color: Color(0xffefe4ce)),
        ),
        FittedBox(
          child: Text(
            target == null ? '—' : remaining(target, time),
            style: const TextStyle(
              color: Color(0xffffdb86),
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(
          date,
          style: const TextStyle(color: Color(0xffd0c8b6), fontSize: 12),
        ),
      ],
    );
  }

  Widget line(
    String a,
    String b,
    String c,
    bool active,
    Widget? check,
    bool track,
  ) => Container(
    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
    decoration: BoxDecoration(
      color: active ? gold.withValues(alpha: .22) : null,
      border: Border(bottom: BorderSide(color: gold.withValues(alpha: .14))),
    ),
    child: Row(
      children: [
        for (final text in [active ? '• $a' : a, b, c])
          Expanded(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
                color: active ? gold : null,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        if (track) SizedBox(width: 36, child: check),
      ],
    ),
  );
  List<Widget> calendarView() {
    final loc = MaterialLocalizations.of(context);
    final dates = List.generate(
      DateTime.utc(month.year, month.month + 1, 0).day,
      (i) => plus(month, i),
    );
    final selectedYear = Hijri.at(month, offset).year;
    final selectedDays = [
      ...events(selectedYear, offset),
      ...events(selectedYear + 1, offset),
    ];
    final local = selectedDays.where(
      (e) => e.date.month == month.month && e.date.year == month.year,
    );
    final future = days.where((e) => !e.date.isBefore(today)).take(9);
    Widget event(HolyDay e) {
      final n = e.date.difference(today).inDays;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.name(tr),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(dateLabel(e.date), style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
            if (n >= 0)
              Text(
                n == 0 ? t('Bugün', 'Today') : t('$n gün', 'In $n days'),
                style: TextStyle(color: gold),
              ),
          ],
        ),
      );
    }

    final start = Hijri.at(month, offset), end = Hijri.at(dates.last, offset);
    return [
      _Sky(
        title: h.label(tr),
        subtitle: loc.formatFullDate(today),
        child: Text(
          future.isEmpty
              ? ''
              : '${future.first.name(tr)}   ·   ${dateLabel(future.first.date)}',
          style: const TextStyle(color: Color(0xffffdb86)),
        ),
      ),
      card([
        nav(
          loc.formatMonthYear(month),
          (i) =>
              setState(() => month = DateTime.utc(month.year, month.month + i)),
          left: month.isAfter(DateTime.utc(today.year - 1, today.month)),
          right: month.isBefore(DateTime.utc(today.year + 2, today.month)),
        ),
        Text(
          '${start.label(tr)} – ${end.label(tr)}',
          textAlign: TextAlign.center,
          style: TextStyle(color: gold, fontSize: 13),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (final name
                in (tr
                    ? ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pa']
                    : ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']))
              Expanded(child: Center(child: Text(name))),
          ],
        ),
        for (var i = 1 - month.weekday; i < dates.length; i += 7)
          Row(
            children: [
              for (int j = i; j < i + 7; j++)
                Expanded(
                  child: j < 0 || j >= dates.length
                      ? const SizedBox.shrink()
                      : dayCell(dates[j], local.any((e) => e.date == dates[j])),
                ),
            ],
          ),
        const Divider(),
        for (final e in local) event(e),
        Text(
          t(
            'Alt satır Hicri günü, nokta dini günü gösterir.',
            'Lower numbers are Hijri dates. Dots mark holy days.',
          ),
          style: const TextStyle(fontSize: 12),
        ),
      ]),
      card([
        headline(t('Yaklaşan dini günler', 'Upcoming holy days')),
        for (final e in future) event(e),
      ]),
    ];
  }

  Widget dayCell(DateTime d, bool holy) {
    final on = d == today;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: on ? gold : null,
      ),
      child: Column(
        children: [
          FittedBox(
            child: Text(
              '${d.day}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: on ? Theme.of(context).colorScheme.onPrimary : null,
              ),
            ),
          ),
          FittedBox(
            child: Text(
              '${Hijri.at(d, offset).day}',
              style: TextStyle(
                fontSize: 12,
                color: on ? Theme.of(context).colorScheme.onPrimary : gold,
              ),
            ),
          ),
          CircleAvatar(
            radius: 2,
            backgroundColor: holy
                ? (on ? Colors.black : gold)
                : Colors.transparent,
          ),
        ],
      ),
    );
  }
}

class _Sky extends StatelessWidget {
  const _Sky({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title, subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xff8e7540)),
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        colors: [Color(0xff292315), Color(0xff131518), Color(0xff101014)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: CustomPaint(
      painter: _Stars(),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 54),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 23,
                  color: Color(0xffffdda0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 40),
              child: Text(
                subtitle,
                style: const TextStyle(color: Color(0xffede4d1), fontSize: 13),
              ),
            ),
            const Divider(color: Color(0x44ffd282), height: 32),
            child,
          ],
        ),
      ),
    ),
  );
}

class _Stars extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = const Color(0xffffd98c);
    final center = Offset(s.width - 43, 40);
    c.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: center, radius: 20)),
        Path()..addOval(
          Rect.fromCircle(center: center + const Offset(8, -6), radius: 18),
        ),
      ),
      p,
    );
    for (int i = 0; i < 14; i++) {
      final o = center + Offset(math.cos(i * 1.8) * 29, math.sin(i * 1.8) * 28);
      c.drawCircle(o, i % 3 == 0 ? 1.4 : .7, p);
    }
  }

  @override
  bool shouldRepaint(_Stars old) => false;
}

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../calendar/almanac.dart';
import '../calendar/reminders.dart';
import 'progress.dart';

typedef NextTime = ({int index, Duration left, String time, bool tomorrow});

NextTime? nextTimeAt(tz.TZDateTime now, List<String> today, String? dawn) {
  for (int i = 0; i < 7; i++) {
    final time = i == 6 ? dawn : today[i];
    if (time == null) return null;
    final parts = time.split(':');
    final at = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + (i == 6 ? 1 : 0),
      int.parse(parts.first),
      int.parse(parts.last),
    );
    if (at.isAfter(now)) {
      return (
        index: i % 6,
        left: at.difference(now),
        time: time,
        tomorrow: i == 6,
      );
    }
  }
  return null;
}

class PrayerHeader extends StatefulWidget {
  const PrayerHeader(this.prefs, this.open, {super.key});
  final SharedPreferences prefs;
  final VoidCallback open;
  @override
  State<PrayerHeader> createState() => _PrayerHeaderState();
}

class _PrayerHeaderState extends State<PrayerHeader> {
  late Timer timer;
  late tz.TZDateTime now;
  List<String>? today;
  String? dawn;
  bool live = false;
  late String city;
  @override
  void initState() {
    super.initState();
    read();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final time = tz.TZDateTime.now(now.location);
      if (civil(time) != civil(now)) {
        read();
      } else {
        now = time;
      }
      setState(() {});
    });
  }

  @override
  void didUpdateWidget(PrayerHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    read();
  }

  void read() {
    final place = selectedCity(widget.prefs);
    now = tz.TZDateTime.now(tz.getLocation(place.zone));
    city = place.name;
    today = null;
    dawn = null;
    live = false;
    try {
      final data = jsonDecode(
        widget.prefs.getString('verifiedClock') ?? 'null',
      );
      if (data is List &&
          data.length == 3 &&
          data[0] == jsonEncode(place.toJson()) &&
          data[1] == dayKey(now)) {
        final times = List<String>.from(data[2]);
        if (times.length == 6 &&
            times.every(
              (v) => RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$').hasMatch(v),
            )) {
          today = times;
          live = true;
        }
      }
    } catch (_) {}
    try {
      today ??= clocks(place, now);
      dawn = clocks(place, plus(now, 1)).first;
    } catch (_) {}
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final tr = lang == 'tr';
    final labels = (switch (lang) {
      'tr' => 'İmsak Güneş Öğle İkindi Akşam Yatsı',
      'id' => 'Subuh Terbit Zuhur Asar Magrib Isya',
      'ar' => 'الفجر الشروق الظهر العصر المغرب العشاء',
      _ => 'Fajr Sunrise Dhuhr Asr Maghrib Isha',
    }).split(' ');
    final times = today;
    final next = times == null ? null : nextTimeAt(now, times, dawn);
    final left = next?.left;
    const accent = Color(0xffffdf91);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return Material(
      color: const Color(0xff123b39),
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.open,
        child: DefaultTextStyle(
          style: DefaultTextStyle.of(
            context,
          ).style.copyWith(color: Colors.white, fontSize: 15),
          child: Column(
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xff103c39),
                      Color(0xff1a514c),
                      Color(0xff277067),
                    ],
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, b) {
                    final art =
                        b.maxWidth >= 320 &&
                        scale < 1.26 &&
                        Directionality.of(context) == TextDirection.ltr;
                    return Stack(
                      children: [
                        if (art)
                          const Positioned(
                            right: 0,
                            bottom: 0,
                            child: ExcludeSemantics(
                              child: CustomPaint(
                                size: Size(144, 144),
                                painter: _Skyline(),
                              ),
                            ),
                          ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            17,
                            art ? 110 : 18,
                            18,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    color: accent,
                                    size: 19,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      city,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right,
                                    color: Colors.white,
                                    size: 19,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              if (next != null && left != null) ...[
                                Text(
                                  '${next.tomorrow ? (tr ? "Yarın " : "Tomorrow ") : ""}${labels[next.index]}  ·  ${next.time}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 18,
                                    color: accent,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(
                                      fontSize: 39,
                                      height: 1.2,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                Text(
                                  '${tr ? "Kalan süre" : "Time left"} · ${live && !next.tomorrow
                                      ? "AlAdhan"
                                      : tr
                                      ? "Yerel hesaplama"
                                      : "Local calculation"}',
                                  style: const TextStyle(
                                    color: Color(0xffc4e5dc),
                                    fontSize: 13,
                                  ),
                                ),
                              ] else
                                Text(
                                  tr
                                      ? 'Namaz vakitlerini aç'
                                      : 'Open prayer times',
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              if (times != null)
                Container(
                  width: double.infinity,
                  color: const Color(0xff102e2c),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 13,
                  ),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final cols = c.maxWidth / scale >= 352
                          ? 6
                          : c.maxWidth / scale >= 196
                          ? 3
                          : c.maxWidth / scale >= 142
                          ? 2
                          : 1;
                      return Wrap(
                        runSpacing: 12,
                        children: [
                          for (int i = 0; i < 6; i++)
                            SizedBox(
                              width: (c.maxWidth - .1) / cols,
                              child: Column(
                                children: [
                                  Text(
                                    labels[i],
                                    style: TextStyle(
                                      fontSize: 14,
                                      color:
                                          next?.index == i &&
                                              next?.tomorrow == false
                                          ? accent
                                          : const Color(0xffbfdbd5),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    times[i],
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color:
                                          next?.index == i &&
                                              next?.tomorrow == false
                                          ? accent
                                          : Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// Layered silhouette drawn locally, isolated from the ticking text.
class _Skyline extends CustomPainter {
  const _Skyline();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint();
    const gold = Color(0xffffdf91);
    for (final a in [
      (22, 39),
      (92, 12),
      (110, 37),
      (78, 59),
      (46, 15),
      (135, 16),
      (19, 80),
      (61, 62),
      (126, 64),
    ]) {
      c.drawCircle(
        Offset(a.$1.toDouble(), a.$2.toDouble()),
        a.$1.isEven ? 1.4 : .8,
        p..color = gold,
      );
    }
    c.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(69, 32), radius: 17)),
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(76, 26), radius: 16)),
      ),
      p..color = gold,
    );
    for (int i = 0; i < 6; i++) {
      c.drawCircle(
        Offset(24.0 * i + 8, 142 - i % 3 * 8),
        23,
        p..color = const Color(0xff29605a),
      );
    }
    const ink = Color(0xff102e2c);
    void tower(double x, double y) {
      c.drawPath(
        Path()
          ..moveTo(x - 4, 144)
          ..lineTo(x - 2.5, y + 16)
          ..lineTo(x, y)
          ..lineTo(x + 2.5, y + 16)
          ..lineTo(x + 4, 144)
          ..close(),
        p..color = ink,
      );
      for (final h in [y + 20, y + 29]) {
        c.drawRect(Rect.fromLTWH(x - 5, h, 10, 3), p);
        c.drawRect(Rect.fromLTWH(x - 3, h - 1, 6, 1), Paint()..color = gold);
      }
    }

    tower(37, 62);
    tower(126, 41);
    void dome(double x, double y, double r) {
      c.drawRect(Rect.fromLTWH(x - 1, y - 8, 2, 10), p..color = gold);
      c.drawCircle(Offset(x, y - 8), 1.8, p);
      c.drawPath(
        Path()
          ..moveTo(x - r, 145)
          ..lineTo(x - r, y + r)
          ..cubicTo(x - r, y + r * .42, x - r * .42, y + r * .42, x, y)
          ..cubicTo(x + r * .42, y + r * .42, x + r, y + r * .42, x + r, y + r)
          ..lineTo(x + r, 145)
          ..close(),
        p..color = ink,
      );
      for (int j = -2; j <= 2; j++) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + j * r * .32 - 1.5, y + r + 3, 3, 8),
            const Radius.circular(2),
          ),
          p..color = const Color(0xffcfa961),
        );
      }
    }

    dome(84, 75, 33);
    dome(40, 110, 18);
    dome(125, 108, 19);
  }

  @override
  bool shouldRepaint(_Skyline old) => false;
}

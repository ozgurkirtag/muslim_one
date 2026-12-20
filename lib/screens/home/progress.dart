import 'dart:async';
import 'dart:convert';
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../calendar/almanac.dart';
import '../calendar/reminders.dart';
import '../prayer_times/place.dart';

final progressVersion = ValueNotifier<int>(0);
String dayKey(DateTime d) => 'day.${d.year}-${two(d.month)}-${two(d.day)}';
List<int> week(SharedPreferences p, DateTime today) =>
    List.generate(7, (i) => p.getInt(dayKey(plus(today, i - 6))) ?? 0);
Future<void> recordTap(DateTime now) async {
  final p = await SharedPreferences.getInstance();
  final key = dayKey(now);
  await p.setInt(key, (p.getInt(key) ?? 0) + 1);
}

Timer? _refresh;
void notifyProgress() {
  _refresh?.cancel();
  _refresh = Timer(const Duration(milliseconds: 250), () {
    progressVersion.value++;
    unawaited(refreshCounter());
  });
}

Future<void> refreshCounter() async {
  try {
    await bridge.invokeMethod('counter');
  } catch (_) {}
}

List<String> clocks(PrayerCity city, DateTime day) {
  final zone = tz.getLocation(city.zone);
  final d = civil(day);
  PrayerTimes calc(DateTime date) => PrayerTimes(
    date: date,
    coordinates: Coordinates(city.latitude, city.longitude),
    calculationParameters: method(city.code),
  );
  var times = calc(d);
  final diff = d
      .difference(civil(tz.TZDateTime.from(times.dhuhr, zone)))
      .inDays;
  if (diff != 0) times = calc(plus(d, diff));
  if (civil(tz.TZDateTime.from(times.dhuhr, zone)) != d) {
    throw const FormatException();
  }
  return [
    for (final dt in [
      times.fajr,
      times.sunrise,
      times.dhuhr,
      times.asr,
      times.maghrib,
      times.isha,
    ])
      hm(tz.TZDateTime.from(dt, zone)),
  ];
}

Future<void> updatePrayerWidget(
  SharedPreferences p, {
  List<String>? live,
  PrayerCity? source,
}) async {
  try {
    final city = selectedCity(p);
    if (source != null &&
        jsonEncode(city.toJson()) != jsonEncode(source.toJson())) {
      return;
    }
    final now = tz.TZDateTime.now(tz.getLocation(city.zone));
    final id = jsonEncode(city.toJson());
    if (live != null) {
      await p.setString('verifiedClock', jsonEncode([id, dayKey(now), live]));
    }
    if (await bridge.invokeMethod<bool>('hasPrayer') != true) return;
    final data = <String, Object>{'zone': city.zone, 'name': city.name};
    final saved = jsonDecode(p.getString('verifiedClock') ?? 'null');
    if (saved is List && saved[0] == id && saved[1] == dayKey(now)) {
      data[dayKey(now)] = saved[2];
      data['verified'] = dayKey(now);
    }
    for (int i = 0; i < 45; i++) {
      final day = plus(now, i);
      try {
        data[dayKey(day)] ??= clocks(city, day);
      } catch (_) {}
    }
    if (id == jsonEncode(selectedCity(p).toJson())) {
      await bridge.invokeMethod('prayers', jsonEncode(data));
    }
  } catch (_) {}
}

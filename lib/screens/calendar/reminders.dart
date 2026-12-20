import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as data;
import 'package:timezone/timezone.dart' as tz;
import '../prayer_times/place.dart';
import 'almanac.dart';

const bridge = MethodChannel('muslim_one/calendar');
const cityKey = 'prayer_times_city';
bool _initialized = false;
PrayerCity selectedCity(SharedPreferences p) {
  if (!_initialized) {
    data.initializeTimeZones();
    _initialized = true;
  }
  try {
    final place = PrayerCity.fromJson(jsonDecode(p.getString(cityKey)!));
    tz.getLocation(place.zone);
    return place;
  } catch (_) {
    return istanbul;
  }
}

int correction(SharedPreferences p) =>
    (p.getInt('hijriOffset') ?? 0).clamp(-2, 2);
const options = ['sahur', 'iftar', 'holy'];
int reminderMinutes(SharedPreferences p, String key) {
  final n = p.getInt('${key}Minutes');
  return n != null && n >= 0 && n < 1440 ? n : (key == 'morning' ? 8 : 20) * 60;
}

List<Map<String, Object>> reminders(
  SharedPreferences p,
  PrayerCity place,
  DateTime now,
) {
  final off = correction(p);
  final tr = p.getBool('calendarTR') ?? true;
  final zone = tz.getLocation(place.zone);
  final year = Hijri.at(tz.TZDateTime.from(now, zone), off).year;
  final result = <Map<String, Object>>[];
  void add(DateTime time, String title, {DateTime? until}) {
    if (time.isAfter(now) &&
        time.difference(now) <= const Duration(days: 370)) {
      result.add({
        'at': time.millisecondsSinceEpoch,
        if (until != null) 'until': until.millisecondsSinceEpoch,
        'title': title,
        'body': '${place.name} · ${hm(time)}',
      });
    }
  }

  for (int y = year; y <= year + 2; y++) {
    if (p.getBool('holy') == true) {
      for (final e in events(y, off)) {
        final d = e.date;
        add(tz.TZDateTime(zone, d.year, d.month, d.day, 9), e.name(tr));
      }
    }
    if (p.getBool('sahur') == true || p.getBool('iftar') == true) {
      if (Hijri.start(y, 9, off).difference(now).inDays > 371 ||
          Hijri.start(y, 10, off).difference(now).inDays < -1) {
        continue;
      }
      for (final row in ramadan(place, y, off)) {
        if (p.getBool('sahur') == true) {
          add(
            row.imsak.subtract(Duration(minutes: p.getInt('leadS') ?? 45)),
            '${tr ? 'Sahur · İmsak' : 'Suhoor · Fajr'} ${hm(row.imsak)}',
            until: row.imsak,
          );
        }
        if (p.getBool('iftar') == true) {
          add(
            row.iftar.subtract(Duration(minutes: p.getInt('leadI') ?? 10)),
            "${tr ? 'İftar' : 'Iftar'} · ${hm(row.iftar)}",
          );
        }
      }
    }
  }
  for (final key in ['morning', 'evening']) {
    if (p.getBool(key) != true) continue;
    final minutes = reminderMinutes(p, key);
    final hour = minutes ~/ 60;
    final local = DateTime.fromMillisecondsSinceEpoch(
      now.millisecondsSinceEpoch,
    );
    DateTime at(int n) =>
        DateTime(local.year, local.month, local.day + n, hour, minutes % 60);
    result.add({
      'at': (at(0).isAfter(local) ? at(0) : at(1)).millisecondsSinceEpoch,
      'dailyHour': hour,
      'dailyMinute': minutes % 60,
      'title': 'Muslim One',
      'body': p.getString('dailyReminderText') ?? 'Time for dhikr',
    });
  }
  result.sort((a, b) => (a['at'] as int).compareTo(b['at'] as int));
  return result;
}

Future<bool> refreshReminders({bool request = false}) async {
  try {
    final p = await SharedPreferences.getInstance();
    if (!request &&
        ![
          'morning',
          'evening',
          ...options,
        ].any((key) => p.getBool(key) == true) &&
        p.getBool('scheduled') != true) {
      return true;
    }
    final place = selectedCity(p);
    final now = tz.TZDateTime.now(tz.getLocation(place.zone));
    late List<Map<String, Object>> rows;
    try {
      rows = reminders(p, place, now);
    } catch (_) {
      // Never keep firing a previous city's schedule on calculation failure.
      await bridge.invokeMethod<bool>('schedule', {
        'ask': false,
        'items': '[]',
      });
      return false;
    }
    final ok =
        await bridge.invokeMethod<bool>('schedule', {
          'ask': request,
          'items': jsonEncode(rows),
        }) ??
        false;
    if (ok) await p.setBool('scheduled', rows.isNotEmpty);
    return ok;
  } catch (_) {
    return false;
  }
}

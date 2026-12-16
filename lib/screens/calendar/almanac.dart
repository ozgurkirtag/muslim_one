import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/timezone.dart' as tz;
import '../prayer_times/place.dart';

// Civil dates use UTC midnight as a calendar key, never as a notification instant.
DateTime civil(DateTime d) => DateTime.utc(d.year, d.month, d.day);
DateTime plus(DateTime d, int n) => civil(d).add(Duration(days: n));
String two(int n) => n.toString().padLeft(2, '0');
String hm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
String remaining(DateTime target, DateTime now) {
  final n = target.difference(now).inSeconds.clamp(0, 1 << 40);
  return '${two(n ~/ 3600)}:${two(n ~/ 60 % 60)}:${two(n % 60)}';
}

class Hijri {
  final int year, month, day;
  const Hijri(this.year, this.month, this.day);
  static const tr = [
    'Muharrem',
    'Safer',
    'Rebiülevvel',
    'Rebiülahir',
    'Cemaziyelevvel',
    'Cemaziyelahir',
    'Recep',
    'Şaban',
    'Ramazan',
    'Şevval',
    'Zilkade',
    'Zilhicce',
  ];
  static const en = [
    'Muharram',
    'Safar',
    'Rabi I',
    'Rabi II',
    'Jumada I',
    'Jumada II',
    'Rajab',
    'Sha’ban',
    'Ramadan',
    'Shawwal',
    'Dhul Qa’dah',
    'Dhul Hijjah',
  ];
  String label(bool turkish) => '$day ${(turkish ? tr : en)[month - 1]} $year';

  // Month anchors checked against Diyanet's annual religious date lists.
  static const starts = [
    20251221,
    20260120,
    20260219,
    20260320,
    20260418,
    20260518,
    20260616,
    20260715,
    20260814,
    20260912,
    20261012,
    20261110,
    20261210,
    20270109,
    20270208,
    20270309,
    20270408,
    20270507,
    20270606,
    20270705,
    20270803,
    20270902,
    20271001,
    20271031,
    20271129,
    20271229,
    20280128,
    20280226,
    20280327,
    20280426,
    20280525,
    20280624,
    20280723,
    20280821,
    20280920,
    20281019,
    20281118,
    20281217,
  ];
  static int ordinal(int y, int m) =>
      354 * (y - 1) + (3 + 11 * y) ~/ 30 + ((m - 1) * 59 + 1) ~/ 2;
  static DateTime start(int y, int m, int offset) {
    final index = (y - 1447) * 12 + m - 7;
    final key = starts[index.clamp(0, starts.length - 1)];
    final anchor = DateTime.utc(key ~/ 10000, key ~/ 100 % 100, key % 100);
    final diff = index < 0
        ? ordinal(y, m) - ordinal(1447, 7)
        : index >= starts.length
        ? ordinal(y, m) - ordinal(1450, 8)
        : 0;
    return plus(anchor, diff - offset);
  }

  factory Hijri.at(DateTime date, int offset) {
    final d = civil(date);
    var y =
        1448 +
        (d.difference(DateTime.utc(2026, 6, 16)).inDays / 354.367).floor();
    while (start(y, 1, offset).isAfter(d)) {
      y--;
    }
    while (!start(y + 1, 1, offset).isAfter(d)) {
      y++;
    }
    var m = 1;
    while (m < 12 && !start(y, m + 1, offset).isAfter(d)) {
      m++;
    }
    return Hijri(y, m, d.difference(start(y, m, offset)).inDays + 1);
  }
}

class HolyDay {
  final DateTime date;
  final String tr, en;
  HolyDay(this.date, this.tr, this.en);
  String name(bool turkish) => turkish ? tr : en;
}

List<HolyDay> events(int y, int offset) {
  DateTime day(int m, int d) => plus(Hijri.start(y, m, offset), d - 1);
  final rajab = day(7, 1);
  return [
    HolyDay(day(1, 1), 'Hicri yılbaşı', 'Islamic New Year'),
    HolyDay(day(1, 10), 'Aşure Günü', 'Ashura'),
    HolyDay(day(3, 11), 'Mevlid Kandili', 'Mawlid night'),
    HolyDay(
      plus(rajab, (DateTime.thursday - rajab.weekday) % 7),
      'Regaip Kandili',
      'Laylat al-Raghaib',
    ),
    HolyDay(day(7, 26), 'Miraç Kandili', 'Isra and Mi’raj'),
    HolyDay(day(8, 14), 'Berat Kandili', 'Mid-Sha’ban night'),
    HolyDay(day(9, 1), 'Ramazan başlangıcı', 'First fast'),
    HolyDay(day(9, 26), 'Kadir Gecesi', 'Night of Power'),
    HolyDay(day(10, 0), 'Ramazan Bayramı arefesi', 'Eid al-Fitr eve'),
    for (int i = 1; i <= 3; i++)
      HolyDay(day(10, i), 'Ramazan Bayramı · $i', 'Eid al-Fitr · $i'),
    HolyDay(day(12, 9), 'Kurban Bayramı arefesi', 'Day of Arafah'),
    for (int i = 10; i <= 13; i++)
      HolyDay(
        day(12, i),
        'Kurban Bayramı · ${i - 9}',
        'Eid al-Adha · ${i - 9}',
      ),
  ];
}

CalculationParameters method(String code) {
  final c = switch (code) {
    'TR' => CalculationMethodParameters.turkiye(),
    'US' || 'CA' => CalculationMethodParameters.northAmerica(),
    'EG' => CalculationMethodParameters.egyptian(),
    'SA' => CalculationMethodParameters.ummAlQura(),
    'IN' || 'PK' || 'BD' || 'AF' => CalculationMethodParameters.karachi(),
    'AE' => CalculationMethodParameters.dubai(),
    'KW' => CalculationMethodParameters.kuwait(),
    'QA' => CalculationMethodParameters.qatar(),
    'ID' => CalculationMethodParameters.indonesian(),
    'SG' => CalculationMethodParameters.singapore(),
    'MY' => CalculationParameters(
      method: CalculationMethod.other,
      fajrAngle: 18,
      ishaAngle: 18,
    ),
    'FR' => CalculationMethodParameters.france(),
    'RU' => CalculationMethodParameters.russia(),
    'TN' => CalculationMethodParameters.tunisia(),
    'DZ' => CalculationMethodParameters.algerian(),
    'MA' => CalculationMethodParameters.morocco(),
    'PT' => CalculationMethodParameters.portugal(),
    'JO' => CalculationMethodParameters.jordan(),
    _ => CalculationMethodParameters.muslimWorldLeague(),
  };
  c.polarCircleResolution = PolarCircleResolution.aqrabBalad;
  return c;
}

const istanbul = PrayerCity(
  name: 'İstanbul',
  country: 'Türkiye',
  code: 'TR',
  latitude: 41.0082,
  longitude: 28.9784,
  zone: 'Europe/Istanbul',
);

class FastDay {
  final DateTime date;
  final tz.TZDateTime imsak, iftar;
  FastDay(this.date, this.imsak, this.iftar);
  factory FastDay.forCity(PrayerCity place, DateTime day) {
    final zone = tz.getLocation(place.zone);
    final d = civil(day);
    PrayerTimes compute(DateTime solarDate) => PrayerTimes(
      date: solarDate,
      coordinates: Coordinates(place.latitude, place.longitude),
      calculationParameters: method(place.code),
    );
    // West longitudes in UTC+13/+14 can put solar noon one day ahead.
    DateTime noon(PrayerTimes t) => civil(tz.TZDateTime.from(t.dhuhr, zone));
    var t = compute(d);
    if (noon(t) != d) t = compute(plus(d, d.difference(noon(t)).inDays));
    final dawn = tz.TZDateTime.from(t.fajr, zone),
        dusk = tz.TZDateTime.from(t.maghrib, zone);
    if (noon(t) != d ||
        !dawn.isBefore(dusk) ||
        civil(dusk) != d ||
        civil(dawn) != d) {
      throw const FormatException('Unsupported solar date');
    }
    return FastDay(d, dawn, dusk);
  }
}

List<FastDay> ramadan(PrayerCity p, int year, int offset) {
  final end = Hijri.start(year, 10, offset);
  return [
    for (var d = Hijri.start(year, 9, offset); d.isBefore(end); d = plus(d, 1))
      FastDay.forCity(p, d),
  ];
}

DateTime? nextTime(List<FastDay> table, DateTime now, bool dawn) {
  for (final row in table) {
    final time = dawn ? row.imsak : row.iftar;
    if (time.isAfter(now)) return time;
  }
  return null;
}

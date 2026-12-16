import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

Future<String> loadCities() async {
  final data = await rootBundle.load('assets/cities/world.gz');
  return compute(
    _decode,
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
}

String _decode(Uint8List bytes) => utf8.decode(gzip.decode(bytes));

String _fold(String value) => value
    .trim()
    .replaceAll('İ', 'i')
    .toLowerCase()
    .replaceAll('ı', 'i')
    .replaceAll('ç', 'c')
    .replaceAll('ğ', 'g')
    .replaceAll('ö', 'o')
    .replaceAll('ş', 's')
    .replaceAll('ü', 'u');

/// Records are population-ranked. Exact names precede prefix matches.
List<List<String>> findCities((String, String) input) {
  final (db, query) = input;
  final key = _fold(query);
  if (key.length < 2 || key.contains(RegExp(r'[|\t\n\r]'))) return [];
  final hits = <int>{};
  final result = <List<String>>[];
  for (final pattern in ['|$key|', '|$key']) {
    int from = 0;
    while (result.length < 15) {
      final index = db.indexOf(pattern, from);
      if (index < 0) break;
      final end = db.indexOf('\n', index);
      from = end + 1;
      if (hits.add(end)) {
        final start = db.lastIndexOf('\n', index) + 1;
        result.add(db.substring(start, end).split('\t').take(7).toList());
      }
    }
  }
  return result;
}

/// Old preferences stored coordinates, not zone IDs. Keep the exact coordinates.
String legacyZone((String, String, double, double) input) {
  final (db, code, lat, lon) = input;
  var best = double.infinity;
  String? zone;
  final scale = math.cos(lat * math.pi / 180);
  var from = 0;
  while (true) {
    final i = db.indexOf('\t$code\t', from);
    if (i < 0) break;
    from = db.indexOf('\n', i) + 1;
    final cols = db.substring(i + code.length + 2, from - 1).split('\t');
    if (cols.length < 5) continue;
    final x = double.tryParse(cols[0]), y = double.tryParse(cols[1]);
    if (x == null || y == null) continue;
    final dLat = x - lat, dLon = ((y - lon + 540) % 360 - 180) * scale;
    final d = dLat * dLat + dLon * dLon;
    if (d < best) {
      best = d;
      zone = cols[3];
    }
    if (d < 1e-10) break;
  }
  if (zone == null) throw const FormatException('Unknown country');
  return zone;
}

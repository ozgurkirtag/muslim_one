class PrayerCity {
  const PrayerCity({
    required this.name,
    required this.country,
    required this.code,
    required this.latitude,
    required this.longitude,
    this.region,
    required this.zone,
  });

  final String name;
  final String country;
  final String code;
  final double latitude;
  final double longitude;
  final String? region;
  final String zone;

  String get display {
    final r = region?.trim();
    if (r != null && r.isNotEmpty && r != name) return '$name, $r, $country';
    return '$name, $country';
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'country': country,
    'code': code,
    'latitude': latitude,
    'longitude': longitude,
    'region': region,
    'zone': zone,
  };

  factory PrayerCity.fromJson(Map<String, dynamic> json) => PrayerCity(
    name: json['name'] as String,
    country: json['country'] as String,
    code: json['code'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    region: json['region'] as String?,
    zone: json['zone'] as String? ?? '',
  );

  factory PrayerCity.fromRow(List<String> r) => PrayerCity(
    name: r[0],
    country: r[1],
    code: r[2],
    latitude: double.parse(r[3]),
    longitude: double.parse(r[4]),
    region: r[5],
    zone: r[6],
  );
}

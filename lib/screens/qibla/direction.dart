import 'dart:math';

const kaabaLatitude = 21.422487;
const kaabaLongitude = 39.826206;

double radians(double degrees) => degrees * pi / 180;

double bearingToKaaba(double latitude, double longitude) {
  final lat = radians(latitude);
  final target = radians(kaabaLatitude);
  final delta = radians(kaabaLongitude - longitude);
  final y = sin(delta) * cos(target);
  final x = cos(lat) * sin(target) - sin(lat) * cos(target) * cos(delta);
  return (atan2(y, x) * 180 / pi) % 360;
}

// Android azimuth is magnetic. East declination is positive.
double trueHeading(double magnetic, double declination) =>
    (magnetic + declination) % 360;

double relativeAngle(double bearing, double heading) =>
    (bearing - heading + 180) % 360 - 180;

// flutter_compass maps Android HIGH/MEDIUM/LOW/UNKNOWN to 15/30/45/null.
bool reliable(double? accuracy) =>
    accuracy != null && accuracy >= 0 && accuracy <= 15;

// Mean Earth radius in km, consistent with the spherical initial bearing.
double distanceToKaaba(double latitude, double longitude) {
  final lat = radians(latitude);
  final target = radians(kaabaLatitude);
  final a =
      pow(sin((target - lat) / 2), 2) +
      cos(lat) *
          cos(target) *
          pow(sin(radians(kaabaLongitude - longitude) / 2), 2);
  return 2 * 6371.0088 * asin(sqrt(a.clamp(0, 1)));
}

// Estimate angular uncertainty on the sphere. Reject near the Kaaba and
// its antipode, where a small positional error can reverse the bearing.
bool usablePosition(double distanceKm, double accuracyMetres) =>
    distanceKm.isFinite &&
    accuracyMetres.isFinite &&
    accuracyMetres > 0 &&
    accuracyMetres < 6371000 * sin(distanceKm / 6371) * sin(radians(4));

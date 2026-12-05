import 'dart:math' as math;

/// Prayer time calculation, Shia Ithna-Ashari (Jafari) parameters:
/// Fajr 16°, Maghrib 4° below horizon, Isha 14°, midnight = midpoint of
/// sunset and next Fajr. Standard solar-position formulas (Meeus, low
/// precision), accurate to about a minute at normal latitudes.
class PrayerCalc {
  PrayerCalc._();

  static const double fajrAngle = 16;
  static const double ishaAngle = 14;
  static const double maghribAngle = 4;

  static double _d2r(double d) => d * math.pi / 180;
  static double _r2d(double r) => r * 180 / math.pi;
  static double _fix(double a, double b) {
    final r = a - b * (a / b).floorToDouble();
    return r < 0 ? r + b : r;
  }

  static double _julian(int y, int m, int d) {
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        d +
        b -
        1524.5;
  }

  /// Returns (declination in degrees, equation of time in hours).
  static (double, double) _sun(double jd) {
    final d = jd - 2451545.0;
    final g = _fix(357.529 + 0.98560028 * d, 360);
    final q = _fix(280.459 + 0.98564736 * d, 360);
    final l = _fix(
      q + 1.915 * math.sin(_d2r(g)) + 0.020 * math.sin(_d2r(2 * g)),
      360,
    );
    final e = 23.439 - 0.00000036 * d;
    final ra =
        _r2d(
          math.atan2(math.cos(_d2r(e)) * math.sin(_d2r(l)), math.cos(_d2r(l))),
        ) /
        15;
    final eqt = q / 15 - _fix(ra, 24);
    final decl = _r2d(math.asin(math.sin(_d2r(e)) * math.sin(_d2r(l))));
    return (decl, eqt);
  }

  /// Prayer times for [date] at [lat]/[lng]; [tzHours] is the UTC offset.
  /// Values are null where the sun never reaches the angle (high latitude).
  static Map<String, DateTime?> compute(
    DateTime date,
    double lat,
    double lng,
    double tzHours, {
    double fajrDeg = fajrAngle,
    double ishaDeg = ishaAngle,
    double maghribDeg = maghribAngle,
    Map<String, int> offsets = const {},
  }) {
    final jd = _julian(date.year, date.month, date.day) - lng / (15 * 24);

    double midDay(double t) => _fix(12 - _sun(jd + t).$2, 24);

    double? angleTime(double angle, double t, {required bool before}) {
      final decl = _sun(jd + t).$1;
      final noon = midDay(t);
      final c =
          (-math.sin(_d2r(angle)) -
              math.sin(_d2r(decl)) * math.sin(_d2r(lat))) /
          (math.cos(_d2r(decl)) * math.cos(_d2r(lat)));
      if (c < -1 || c > 1) return null;
      final tt = _r2d(math.acos(c)) / 15;
      return noon + (before ? -tt : tt);
    }

    double? asrTime(double t) {
      final decl = _sun(jd + t).$1;
      final angle = -_r2d(
        math.atan(1 / (1 + math.tan(_d2r((lat - decl).abs())))),
      );
      return angleTime(angle, t, before: false);
    }

    final fajr = angleTime(fajrDeg, 5 / 24, before: true);
    final sunrise = angleTime(0.833, 6 / 24, before: true);
    final dhuhr = midDay(12 / 24);
    final asr = asrTime(13 / 24);
    final sunset = angleTime(0.833, 18 / 24, before: false);
    final maghrib = angleTime(maghribDeg, 18 / 24, before: false);
    final isha = angleTime(ishaDeg, 18 / 24, before: false);
    double? midnight;
    if (sunset != null && fajr != null) {
      midnight = sunset + ((fajr + 24) - sunset) / 2;
    }

    final adjust = tzHours - lng / 15;
    DateTime? at(double? h, [String? name]) {
      if (h == null || h.isNaN) return null;
      final minutes = ((h + adjust) * 60).round() + (offsets[name] ?? 0);
      return DateTime(
        date.year,
        date.month,
        date.day,
      ).add(Duration(minutes: minutes));
    }

    return {
      'Fajr': at(fajr, 'Fajr'),
      'Sunrise': at(sunrise),
      'Dhuhr': at(dhuhr, 'Dhuhr'),
      'Asr': at(asr, 'Asr'),
      'Sunset': at(sunset),
      'Maghrib': at(maghrib, 'Maghrib'),
      'Isha': at(isha, 'Isha'),
      'Midnight': at(midnight),
    };
  }

  /// Great-circle bearing from the location to the Kaaba, degrees from
  /// true north.
  static double qiblaBearing(double lat, double lng) {
    const kLat = 21.422487, kLng = 39.826206;
    final p1 = _d2r(lat), p2 = _d2r(kLat), dl = _d2r(kLng - lng);
    final y = math.sin(dl);
    final x = math.cos(p1) * math.tan(p2) - math.sin(p1) * math.cos(dl);
    return _fix(_r2d(math.atan2(y, x)), 360);
  }
}

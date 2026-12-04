import 'dart:math' as math;

/// A prayer-time calculation method.
///
/// [maghribAngle] null means Maghrib is at sunset (+[maghribMinutes]).
/// [ishaMinutes] non-null means Isha is that many minutes after Maghrib.
/// [jafariMidnight] true: midnight is halfway between sunset and Fajr
/// (Shia); false: halfway between sunset and sunrise.
class PrayerMethod {
  const PrayerMethod(
    this.key,
    this.name, {
    required this.fajrAngle,
    this.ishaAngle,
    this.ishaMinutes,
    this.maghribAngle,
    this.maghribMinutes = 0,
    this.jafariMidnight = false,
  });

  final String key;
  final String name;
  final double fajrAngle;
  final double? ishaAngle;
  final int? ishaMinutes;
  final double? maghribAngle;
  final int maghribMinutes;
  final bool jafariMidnight;

  /// Shia Ithna-Ashari, Leva Institute (Qum): Fajr 16°, Maghrib 4° (the
  /// eastern redness has gone), Isha 14°.
  static const jafari = PrayerMethod(
    'jafari',
    'Shia Ithna-Ashari (Jafari)',
    fajrAngle: 16,
    ishaAngle: 14,
    maghribAngle: 4,
    jafariMidnight: true,
  );

  /// Institute of Geophysics, University of Tehran.
  static const tehran = PrayerMethod(
    'tehran',
    'Institute of Geophysics, Tehran',
    fajrAngle: 17.7,
    ishaAngle: 14,
    maghribAngle: 4.5,
    jafariMidnight: true,
  );

  static const karachi = PrayerMethod(
    'karachi',
    'University of Islamic Sciences, Karachi',
    fajrAngle: 18,
    ishaAngle: 18,
  );
  static const mwl = PrayerMethod(
    'mwl',
    'Muslim World League',
    fajrAngle: 18,
    ishaAngle: 17,
  );
  static const isna = PrayerMethod(
    'isna',
    'ISNA (North America)',
    fajrAngle: 15,
    ishaAngle: 15,
  );
  static const egypt = PrayerMethod(
    'egypt',
    'Egyptian General Authority',
    fajrAngle: 19.5,
    ishaAngle: 17.5,
  );
  static const makkah = PrayerMethod(
    'makkah',
    'Umm al-Qura, Makkah',
    fajrAngle: 18.5,
    ishaMinutes: 90,
  );

  static const all = [jafari, tehran, karachi, mwl, isna, egypt, makkah];

  static PrayerMethod byKey(String? key) =>
      all.firstWhere((m) => m.key == key, orElse: () => jafari);
}

/// Prayer time calculation. Default parameters are Shia Ithna-Ashari
/// (Jafari): Fajr 16°, Maghrib 4° below horizon, Isha 14°, midnight =
/// midpoint of sunset and next Fajr. Standard solar-position formulas
/// (Meeus, low precision), accurate to about a minute at normal latitudes.
class PrayerCalc {
  PrayerCalc._();

  static const double fajrAngle = 16;
  static const double ishaAngle = 14;
  static const double maghribAngle = 4;

  /// Names in display order. The five daily prayers are [obligatory].
  static const names = [
    'Fajr',
    'Sunrise',
    'Dhuhr',
    'Asr',
    'Sunset',
    'Maghrib',
    'Isha',
    'Midnight',
  ];
  static const obligatory = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

  static const kaabaLat = 21.422487, kaabaLng = 39.826206;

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
    var eqt = q / 15 - _fix(ra, 24);
    if (eqt > 12) eqt -= 24;
    if (eqt < -12) eqt += 24;
    final decl = _r2d(math.asin(math.sin(_d2r(e)) * math.sin(_d2r(l))));
    return (decl, eqt);
  }

  /// Times as hours of local mean solar time at [lng] (null = never).
  static Map<String, double?> _hours(
    DateTime date,
    double lat,
    double lng,
    PrayerMethod m,
  ) {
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

    var fajr = angleTime(m.fajrAngle, 5 / 24, before: true);
    final sunrise = angleTime(0.833, 6 / 24, before: true);
    final dhuhr = midDay(12 / 24);
    final asr = asrTime(13 / 24);
    final sunset = angleTime(0.833, 18 / 24, before: false);
    var maghrib = m.maghribAngle == null
        ? (sunset == null ? null : sunset + m.maghribMinutes / 60)
        : angleTime(m.maghribAngle!, 18 / 24, before: false);
    var isha = m.ishaMinutes != null
        ? (maghrib == null ? null : maghrib + m.ishaMinutes! / 60)
        : angleTime(m.ishaAngle ?? 17, 18 / 24, before: false);

    // High latitudes (e.g. UK summer): when the sun never gets low enough,
    // or the time falls too far into the night, use the angle-based rule
    // (a portion of the night = angle / 60), as PrayTimes does.
    if (sunrise != null && sunset != null) {
      final night = 24 - (sunset - sunrise);
      double? limit(double? t, double base, double angle, bool before) {
        final portion = night * angle / 60;
        if (t == null || t.isNaN) {
          return before ? base - portion : base + portion;
        }
        final diff = before ? base - t : t - base;
        if (diff > portion) return before ? base - portion : base + portion;
        return t;
      }

      fajr = limit(fajr, sunrise, m.fajrAngle, true);
      if (m.maghribAngle != null) {
        maghrib = limit(maghrib, sunset, m.maghribAngle!, false);
      }
      if (m.ishaMinutes == null) {
        isha = limit(isha, sunset, m.ishaAngle ?? 17, false);
      } else if (maghrib != null) {
        isha = maghrib + m.ishaMinutes! / 60;
      }
    }
    double? midnight;
    if (m.jafariMidnight) {
      if (sunset != null && fajr != null) {
        midnight = sunset + ((fajr + 24) - sunset) / 2;
      }
    } else if (sunset != null && sunrise != null) {
      midnight = sunset + ((sunrise + 24) - sunset) / 2;
    }
    return {
      'Fajr': fajr,
      'Sunrise': sunrise,
      'Dhuhr': dhuhr,
      'Asr': asr,
      'Sunset': sunset,
      'Maghrib': maghrib,
      'Isha': isha,
      'Midnight': midnight,
    };
  }

  /// Prayer times for [date] at [lat]/[lng]; [tzHours] is the UTC offset.
  /// Values are null where the sun never reaches the angle (high latitude).
  /// [offsets] adds minutes per prayer name (manual adjustment).
  static Map<String, DateTime?> compute(
    DateTime date,
    double lat,
    double lng,
    double tzHours, {
    PrayerMethod method = PrayerMethod.jafari,
    Map<String, int> offsets = const {},
  }) {
    final h = _hours(date, lat, lng, method);
    final adjust = tzHours - lng / 15;
    return {
      for (final e in h.entries)
        e.key: e.value == null || e.value!.isNaN
            ? null
            : DateTime(date.year, date.month, date.day).add(
                Duration(
                  minutes:
                      ((e.value! + adjust) * 60).round() +
                      (offsets[e.key] ?? 0),
                ),
              ),
    };
  }

  /// Prayer times for the local calendar [date] at [lat]/[lng], returned in
  /// the device's local time. Computed in UTC first, so daylight-saving
  /// changes are handled by the platform's time-zone rules.
  static Map<String, DateTime?> computeLocal(
    DateTime date,
    double lat,
    double lng, {
    PrayerMethod method = PrayerMethod.jafari,
    Map<String, int> offsets = const {},
  }) {
    final h = _hours(date, lat, lng, method);
    final base = DateTime.utc(date.year, date.month, date.day);
    return {
      for (final e in h.entries)
        e.key: e.value == null || e.value!.isNaN
            ? null
            : base
                  .add(
                    Duration(
                      minutes:
                          ((e.value! - lng / 15) * 60).round() +
                          (offsets[e.key] ?? 0),
                    ),
                  )
                  .toLocal(),
    };
  }

  /// Great-circle bearing from the location to the Kaaba, degrees from
  /// true north.
  static double qiblaBearing(double lat, double lng) {
    final p1 = _d2r(lat), p2 = _d2r(kaabaLat), dl = _d2r(kaabaLng - lng);
    final y = math.sin(dl);
    final x = math.cos(p1) * math.tan(p2) - math.sin(p1) * math.cos(dl);
    return _fix(_r2d(math.atan2(y, x)), 360);
  }

  /// Great-circle distance to the Kaaba in kilometres.
  static double distanceToKaaba(double lat, double lng) =>
      distanceKm(lat, lng, kaabaLat, kaabaLng);

  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    final dLat = _d2r(lat2 - lat1), dLng = _d2r(lng2 - lng1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_d2r(lat1)) *
            math.cos(_d2r(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  /// Sun position at [utc] seen from [lat]/[lng]:
  /// (azimuth in degrees from true north, altitude in degrees).
  static (double, double) sunPosition(DateTime utc, double lat, double lng) {
    final t = utc.toUtc();
    final jd =
        _julian(t.year, t.month, t.day) +
        (t.hour + t.minute / 60 + t.second / 3600) / 24;
    final (decl, eqt) = _sun(jd);
    final utcHours = t.hour + t.minute / 60 + t.second / 3600;
    final solar = utcHours + lng / 15 + eqt;
    final ha = _d2r((solar - 12) * 15);
    final phi = _d2r(lat), d = _d2r(decl);
    final alt = math.asin(
      math.sin(phi) * math.sin(d) + math.cos(phi) * math.cos(d) * math.cos(ha),
    );
    final az = math.atan2(
      -math.sin(ha),
      math.tan(d) * math.cos(phi) - math.sin(phi) * math.cos(ha),
    );
    return (_fix(_r2d(az), 360), _r2d(alt));
  }
}

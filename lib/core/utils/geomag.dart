import 'dart:math' as math;

/// Magnetic declination from the World Magnetic Model WMM2025
/// (NOAA NCEI / BGS, public domain, valid 2025.0–2030.0).
///
/// A phone compass points to magnetic north. Adding the declination gives
/// true (geographic) north, which is what the Qibla bearing is measured
/// from. In Pakistan the difference is small (~2–3°) but elsewhere it can
/// reach 10–20°, which is why the old compass could look "wrong".
class Geomag {
  Geomag._();

  static const double epoch = 2025.0;

  // n, m, g, h, dg/dt, dh/dt
  static const List<List<double>> _cof = [
    [1, 0, -29351.8, 0.0, 12.0, 0.0],
    [1, 1, -1410.8, 4545.4, 9.7, -21.5],
    [2, 0, -2556.6, 0.0, -11.6, 0.0],
    [2, 1, 2951.1, -3133.6, -5.2, -27.7],
    [2, 2, 1649.3, -815.1, -8.0, -12.1],
    [3, 0, 1361.0, 0.0, -1.3, 0.0],
    [3, 1, -2404.1, -56.6, -4.2, 4.0],
    [3, 2, 1243.8, 237.5, 0.4, -0.3],
    [3, 3, 453.6, -549.5, -15.6, -4.1],
    [4, 0, 895.0, 0.0, -1.6, 0.0],
    [4, 1, 799.5, 278.6, -2.4, -1.1],
    [4, 2, 55.7, -133.9, -6.0, 4.1],
    [4, 3, -281.1, 212.0, 5.6, 1.6],
    [4, 4, 12.1, -375.6, -7.0, -4.4],
    [5, 0, -233.2, 0.0, 0.6, 0.0],
    [5, 1, 368.9, 45.4, 1.4, -0.5],
    [5, 2, 187.2, 220.2, 0.0, 2.2],
    [5, 3, -138.7, -122.9, 0.6, 0.4],
    [5, 4, -142.0, 43.0, 2.2, 1.7],
    [5, 5, 20.9, 106.1, 0.9, 1.9],
    [6, 0, 64.4, 0.0, -0.2, 0.0],
    [6, 1, 63.8, -18.4, -0.4, 0.3],
    [6, 2, 76.9, 16.8, 0.9, -1.6],
    [6, 3, -115.7, 48.8, 1.2, -0.4],
    [6, 4, -40.9, -59.8, -0.9, 0.9],
    [6, 5, 14.9, 10.9, 0.3, 0.7],
    [6, 6, -60.7, 72.7, 0.9, 0.9],
    [7, 0, 79.5, 0.0, -0.0, 0.0],
    [7, 1, -77.0, -48.9, -0.1, 0.6],
    [7, 2, -8.8, -14.4, -0.1, 0.5],
    [7, 3, 59.3, -1.0, 0.5, -0.8],
    [7, 4, 15.8, 23.4, -0.1, 0.0],
    [7, 5, 2.5, -7.4, -0.8, -1.0],
    [7, 6, -11.1, -25.1, -0.8, 0.6],
    [7, 7, 14.2, -2.3, 0.8, -0.2],
    [8, 0, 23.2, 0.0, -0.1, 0.0],
    [8, 1, 10.8, 7.1, 0.2, -0.2],
    [8, 2, -17.5, -12.6, 0.0, 0.5],
    [8, 3, 2.0, 11.4, 0.5, -0.4],
    [8, 4, -21.7, -9.7, -0.1, 0.4],
    [8, 5, 16.9, 12.7, 0.3, -0.5],
    [8, 6, 15.0, 0.7, 0.2, -0.6],
    [8, 7, -16.8, -5.2, -0.0, 0.3],
    [8, 8, 0.9, 3.9, 0.2, 0.2],
    [9, 0, 4.6, 0.0, -0.0, 0.0],
    [9, 1, 7.8, -24.8, -0.1, -0.3],
    [9, 2, 3.0, 12.2, 0.1, 0.3],
    [9, 3, -0.2, 8.3, 0.3, -0.3],
    [9, 4, -2.5, -3.3, -0.3, 0.3],
    [9, 5, -13.1, -5.2, 0.0, 0.2],
    [9, 6, 2.4, 7.2, 0.3, -0.1],
    [9, 7, 8.6, -0.6, -0.1, -0.2],
    [9, 8, -8.7, 0.8, 0.1, 0.4],
    [9, 9, -12.9, 10.0, -0.1, 0.1],
    [10, 0, -1.3, 0.0, 0.1, 0.0],
    [10, 1, -6.4, 3.3, 0.0, 0.0],
    [10, 2, 0.2, 0.0, 0.1, -0.0],
    [10, 3, 2.0, 2.4, 0.1, -0.2],
    [10, 4, -1.0, 5.3, -0.0, 0.1],
    [10, 5, -0.6, -9.1, -0.3, -0.1],
    [10, 6, -0.9, 0.4, 0.0, 0.1],
    [10, 7, 1.5, -4.2, -0.1, 0.0],
    [10, 8, 0.9, -3.8, -0.1, -0.1],
    [10, 9, -2.7, 0.9, -0.0, 0.2],
    [10, 10, -3.9, -9.1, -0.0, -0.0],
    [11, 0, 2.9, 0.0, 0.0, 0.0],
    [11, 1, -1.5, 0.0, -0.0, -0.0],
    [11, 2, -2.5, 2.9, 0.0, 0.1],
    [11, 3, 2.4, -0.6, 0.0, -0.0],
    [11, 4, -0.6, 0.2, 0.0, 0.1],
    [11, 5, -0.1, 0.5, -0.1, -0.0],
    [11, 6, -0.6, -0.3, 0.0, -0.0],
    [11, 7, -0.1, -1.2, -0.0, 0.1],
    [11, 8, 1.1, -1.7, -0.1, -0.0],
    [11, 9, -1.0, -2.9, -0.1, 0.0],
    [11, 10, -0.2, -1.8, -0.1, 0.0],
    [11, 11, 2.6, -2.3, -0.1, 0.0],
    [12, 0, -2.0, 0.0, 0.0, 0.0],
    [12, 1, -0.2, -1.3, 0.0, -0.0],
    [12, 2, 0.3, 0.7, -0.0, 0.0],
    [12, 3, 1.2, 1.0, -0.0, -0.1],
    [12, 4, -1.3, -1.4, -0.0, 0.1],
    [12, 5, 0.6, -0.0, -0.0, -0.0],
    [12, 6, 0.6, 0.6, 0.1, -0.0],
    [12, 7, 0.5, -0.1, -0.0, -0.0],
    [12, 8, -0.1, 0.8, 0.0, 0.0],
    [12, 9, -0.4, 0.1, 0.0, -0.0],
    [12, 10, -0.2, -1.0, -0.1, -0.0],
    [12, 11, -1.3, 0.1, -0.0, 0.0],
    [12, 12, -0.7, 0.2, -0.1, -0.1],
  ];

  static const int _maxOrd = 12;
  static List<List<double>>? _c, _cd, _k;
  static List<double>? _fn, _fm;

  static void _init() {
    if (_c != null) return;
    List<List<double>> grid() =>
        List.generate(13, (_) => List<double>.filled(13, 0));
    final c = grid(), cd = grid(), k = grid(), snorm = grid();
    for (final r in _cof) {
      final n = r[0].toInt(), m = r[1].toInt();
      if (m <= n) {
        c[m][n] = r[2];
        cd[m][n] = r[4];
        if (m != 0) {
          c[n][m - 1] = r[3];
          cd[n][m - 1] = r[5];
        }
      }
    }
    snorm[0][0] = 1;
    for (var n = 1; n <= _maxOrd; n++) {
      snorm[0][n] = snorm[0][n - 1] * (2 * n - 1) / n;
      var j = 2.0;
      for (var m = 0; m <= n; m++) {
        k[m][n] = ((n - 1) * (n - 1) - m * m) / ((2 * n - 1) * (2 * n - 3));
        if (m > 0) {
          final flnmj = (n - m + 1) * j / (n + m);
          snorm[m][n] = snorm[m - 1][n] * math.sqrt(flnmj);
          j = 1;
          c[n][m - 1] = snorm[m][n] * c[n][m - 1];
          cd[n][m - 1] = snorm[m][n] * cd[n][m - 1];
        }
        c[m][n] = snorm[m][n] * c[m][n];
        cd[m][n] = snorm[m][n] * cd[m][n];
      }
    }
    _fn = [for (var i = 0; i <= _maxOrd; i++) i + 1.0];
    _fm = [for (var i = 0; i <= _maxOrd; i++) i.toDouble()];
    k[1][1] = 0;
    _c = c;
    _cd = cd;
    _k = k;
  }

  /// Decimal year of [d] (e.g. 2026.93).
  static double decimalYear(DateTime d) {
    final start = DateTime.utc(d.year);
    final end = DateTime.utc(d.year + 1);
    return d.year +
        d.toUtc().difference(start).inSeconds / end.difference(start).inSeconds;
  }

  /// Declination in degrees (east positive) at [lat], [lng] (degrees),
  /// altitude [altKm] above the ellipsoid, on [date].
  static double declination(
    double lat,
    double lng, {
    double altKm = 0,
    DateTime? date,
  }) {
    _init();
    final c = _c!, cd = _cd!, k = _k!, fn = _fn!, fm = _fm!;
    final year = decimalYear(date ?? DateTime.now());
    final dt = year.clamp(epoch, epoch + 5.0) - epoch;
    const dtr = math.pi / 180;
    final rlat = lat.clamp(-89.9999, 89.9999) * dtr, rlon = lng * dtr;
    final srlon = math.sin(rlon), crlon = math.cos(rlon);
    final srlat = math.sin(rlat), crlat = math.cos(rlat);
    final srlat2 = srlat * srlat, crlat2 = crlat * crlat;
    const a = 6378.137, b = 6356.7523142, re = 6371.2;
    const a2 = a * a, b2 = b * b, c2 = a2 - b2;
    const a4 = a2 * a2, b4 = b2 * b2, c4 = a4 - b4;
    final sp = List<double>.filled(13, 0), cp = List<double>.filled(13, 0);
    sp[0] = 0;
    cp[0] = 1;
    sp[1] = srlon;
    cp[1] = crlon;
    final q = math.sqrt(a2 - c2 * srlat2);
    final q1 = altKm * q;
    final q2 = math.pow((q1 + a2) / (q1 + b2), 2).toDouble();
    final ct = srlat / math.sqrt(q2 * crlat2 + srlat2);
    final st = math.sqrt(1 - ct * ct);
    final r2 = altKm * altKm + 2 * q1 + (a4 - c4 * srlat2) / (q * q);
    final r = math.sqrt(r2);
    final d = math.sqrt(a2 * crlat2 + b2 * srlat2);
    final ca = (altKm + d) / r;
    final sa = c2 * crlat * srlat / (r * d);
    for (var m = 2; m <= _maxOrd; m++) {
      sp[m] = sp[1] * cp[m - 1] + cp[1] * sp[m - 1];
      cp[m] = cp[1] * cp[m - 1] - sp[1] * sp[m - 1];
    }
    final aor = re / r;
    var ar = aor * aor;
    var br = 0.0, bt = 0.0, bp = 0.0, bpp = 0.0;
    final p = List.generate(13, (_) => List<double>.filled(13, 0));
    final dp = List.generate(13, (_) => List<double>.filled(13, 0));
    final tc = List.generate(13, (_) => List<double>.filled(13, 0));
    final pp = List<double>.filled(13, 0);
    p[0][0] = 1;
    pp[0] = 1;
    for (var n = 1; n <= _maxOrd; n++) {
      ar = ar * aor;
      for (var m = 0; m <= n; m++) {
        if (n == m) {
          p[m][n] = st * p[m - 1][n - 1];
          dp[m][n] = st * dp[m - 1][n - 1] + ct * p[m - 1][n - 1];
        } else if (n == 1 && m == 0) {
          p[m][n] = ct * p[m][n - 1];
          dp[m][n] = ct * dp[m][n - 1] - st * p[m][n - 1];
        } else if (n > 1 && n != m) {
          if (m > n - 2) {
            p[m][n - 2] = 0;
            dp[m][n - 2] = 0;
          }
          p[m][n] = ct * p[m][n - 1] - k[m][n] * p[m][n - 2];
          dp[m][n] =
              ct * dp[m][n - 1] - st * p[m][n - 1] - k[m][n] * dp[m][n - 2];
        }
        tc[m][n] = c[m][n] + dt * cd[m][n];
        if (m != 0) tc[n][m - 1] = c[n][m - 1] + dt * cd[n][m - 1];
        final par = ar * p[m][n];
        double temp1, temp2;
        if (m == 0) {
          temp1 = tc[m][n] * cp[m];
          temp2 = tc[m][n] * sp[m];
        } else {
          temp1 = tc[m][n] * cp[m] + tc[n][m - 1] * sp[m];
          temp2 = tc[m][n] * sp[m] - tc[n][m - 1] * cp[m];
        }
        bt = bt - ar * temp1 * dp[m][n];
        bp += fm[m] * temp2 * par;
        br += fn[n] * temp1 * par;
        if (st == 0 && m == 1) {
          pp[n] = n == 1 ? pp[n - 1] : ct * pp[n - 1] - k[m][n] * pp[n - 2];
          bpp += fm[m] * temp2 * ar * pp[n];
        }
      }
    }
    bp = st == 0 ? bpp : bp / st;
    final bx = -bt * ca - br * sa;
    final by = bp;
    return math.atan2(by, bx) / dtr;
  }
}

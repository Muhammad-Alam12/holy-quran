import '../duas/data/dua_models.dart';

/// Today's dua and ziyarat, read from the bundled library: the dua and
/// ziyarat of the weekday (Mafatih "days of the week" section).
class DailyRecommendation {
  const DailyRecommendation(this.dua, this.ziyarat);
  final DuaInfo? dua;
  final DuaInfo? ziyarat;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static DailyRecommendation forDay(DateTime day, List<DuaInfo> all) {
    final name = _days[day.weekday - 1].toLowerCase();
    DuaInfo? pick(bool Function(DuaInfo) test) {
      for (final d in all) {
        if (test(d)) return d;
      }
      return null;
    }

    final dua = pick((d) {
      final n = d.name.toLowerCase();
      return d.category == 'week' && n.contains('dua') && n.contains(name);
    });
    final ziyarat = pick((d) {
      final n = d.name.toLowerCase();
      return n.contains('ziarat for $name') || n.contains('ziyarat for $name');
    });
    if (dua != null || ziyarat != null) {
      return DailyRecommendation(dua, ziyarat);
    }

    // Fallback when the weekday texts are absent: rotate through famous
    // duas and ziyarat by day number.
    final famous = all.where((d) => d.category == 'famous').toList();
    final ziy = all.where((d) => d.category == 'ziyarat').toList();
    final n =
        DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    return DailyRecommendation(
      famous.isEmpty ? null : famous[n % famous.length],
      ziy.isEmpty ? null : ziy[n % ziy.length],
    );
  }
}

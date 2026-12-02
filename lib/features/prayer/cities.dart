import '../../core/utils/prayer_calc.dart';

/// A city for the manual location picker (used when GPS is unavailable).
class City {
  const City(this.name, this.urdu, this.country, this.lat, this.lng);
  final String name;
  final String urdu;
  final String country;
  final double lat;
  final double lng;
}

/// Built-in offline list: Pakistan first, then Shia centres and cities with
/// large communities. Coordinates are city centres.
class Cities {
  Cities._();

  static const all = [
    City('Rawalpindi', 'راولپنڈی', 'Pakistan', 33.5651, 73.0169),
    City('Islamabad', 'اسلام آباد', 'Pakistan', 33.6844, 73.0479),
    City('Lahore', 'لاہور', 'Pakistan', 31.5204, 74.3587),
    City('Karachi', 'کراچی', 'Pakistan', 24.8607, 67.0011),
    City('Peshawar', 'پشاور', 'Pakistan', 34.0151, 71.5249),
    City('Quetta', 'کوئٹہ', 'Pakistan', 30.1798, 66.9750),
    City('Multan', 'ملتان', 'Pakistan', 30.1575, 71.5249),
    City('Faisalabad', 'فیصل آباد', 'Pakistan', 31.4504, 73.1350),
    City('Hyderabad (Sindh)', 'حیدرآباد', 'Pakistan', 25.3960, 68.3578),
    City('Gujranwala', 'گوجرانوالہ', 'Pakistan', 32.1877, 74.1945),
    City('Sialkot', 'سیالکوٹ', 'Pakistan', 32.4945, 74.5229),
    City('Sargodha', 'سرگودھا', 'Pakistan', 32.0836, 72.6711),
    City('Bahawalpur', 'بہاولپور', 'Pakistan', 29.3956, 71.6836),
    City('Jhang', 'جھنگ', 'Pakistan', 31.2781, 72.3317),
    City('Dera Ismail Khan', 'ڈیرہ اسماعیل خان', 'Pakistan', 31.8314, 70.9019),
    City('Kohat', 'کوہاٹ', 'Pakistan', 33.5869, 71.4429),
    City('Parachinar', 'پاراچنار', 'Pakistan', 33.8992, 70.1008),
    City('Gilgit', 'گلگت', 'Pakistan', 35.9208, 74.3080),
    City('Skardu', 'سکردو', 'Pakistan', 35.2971, 75.6333),
    City('Muzaffarabad', 'مظفرآباد', 'Pakistan', 34.3700, 73.4711),
    City('Abbottabad', 'ایبٹ آباد', 'Pakistan', 34.1688, 73.2215),
    City('Sukkur', 'سکھر', 'Pakistan', 27.7052, 68.8574),
    City('Najaf', 'نجف', 'Iraq', 32.0003, 44.3354),
    City('Karbala', 'کربلا', 'Iraq', 32.6160, 44.0249),
    City('Baghdad (Kadhimiya)', 'بغداد (کاظمین)', 'Iraq', 33.3800, 44.3380),
    City('Samarra', 'سامرا', 'Iraq', 34.1983, 43.8742),
    City('Basra', 'بصرہ', 'Iraq', 30.5085, 47.7804),
    City('Qom', 'قم', 'Iran', 34.6416, 50.8746),
    City('Mashhad', 'مشہد', 'Iran', 36.2970, 59.6062),
    City('Tehran', 'تہران', 'Iran', 35.6892, 51.3890),
    City('Isfahan', 'اصفہان', 'Iran', 32.6539, 51.6660),
    City('Makkah', 'مکہ مکرمہ', 'Saudi Arabia', 21.4225, 39.8262),
    City('Madinah', 'مدینہ منورہ', 'Saudi Arabia', 24.4672, 39.6111),
    City('Qatif', 'قطیف', 'Saudi Arabia', 26.5196, 50.0115),
    City('Damascus', 'دمشق', 'Syria', 33.5138, 36.2765),
    City('Beirut', 'بیروت', 'Lebanon', 33.8938, 35.5018),
    City('Manama', 'منامہ', 'Bahrain', 26.2285, 50.5860),
    City('Kuwait City', 'کویت', 'Kuwait', 29.3759, 47.9774),
    City('Dubai', 'دبئی', 'UAE', 25.2048, 55.2708),
    City('Abu Dhabi', 'ابوظہبی', 'UAE', 24.4539, 54.3773),
    City('Doha', 'دوحہ', 'Qatar', 25.2854, 51.5310),
    City('Muscat', 'مسقط', 'Oman', 23.5880, 58.3829),
    City('Kabul', 'کابل', 'Afghanistan', 34.5553, 69.2075),
    City('Baku', 'باکو', 'Azerbaijan', 40.4093, 49.8671),
    City('Lucknow', 'لکھنؤ', 'India', 26.8467, 80.9462),
    City('Delhi', 'دہلی', 'India', 28.6139, 77.2090),
    City('Mumbai', 'ممبئی', 'India', 19.0760, 72.8777),
    City('Hyderabad (India)', 'حیدرآباد دکن', 'India', 17.3850, 78.4867),
    City('Srinagar', 'سری نگر', 'India', 34.0837, 74.7973),
    City('Kargil', 'کرگل', 'India', 34.5539, 76.1349),
    City('Dhaka', 'ڈھاکہ', 'Bangladesh', 23.8103, 90.4125),
    City('Istanbul', 'استنبول', 'Turkey', 41.0082, 28.9784),
    City('Cairo', 'قاہرہ', 'Egypt', 30.0444, 31.2357),
    City('Dar es Salaam', 'دارالسلام', 'Tanzania', -6.7924, 39.2083),
    City('Nairobi', 'نیروبی', 'Kenya', -1.2921, 36.8219),
    City('London', 'لندن', 'UK', 51.5074, -0.1278),
    City('Birmingham', 'برمنگھم', 'UK', 52.4862, -1.8904),
    City('Manchester', 'مانچسٹر', 'UK', 53.4808, -2.2426),
    City('Paris', 'پیرس', 'France', 48.8566, 2.3522),
    City('Berlin', 'برلن', 'Germany', 52.5200, 13.4050),
    City('Oslo', 'اوسلو', 'Norway', 59.9139, 10.7522),
    City('Stockholm', 'اسٹاک ہوم', 'Sweden', 59.3293, 18.0686),
    City('Toronto', 'ٹورنٹو', 'Canada', 43.6532, -79.3832),
    City('Vancouver', 'وینکوور', 'Canada', 49.2827, -123.1207),
    City('New York', 'نیویارک', 'USA', 40.7128, -74.0060),
    City('Chicago', 'شکاگو', 'USA', 41.8781, -87.6298),
    City('Houston', 'ہیوسٹن', 'USA', 29.7604, -95.3698),
    City('Dearborn', 'ڈیئربورن', 'USA', 42.3223, -83.1763),
    City('Los Angeles', 'لاس اینجلس', 'USA', 34.0522, -118.2437),
    City('Sydney', 'سڈنی', 'Australia', -33.8688, 151.2093),
    City('Melbourne', 'میلبورن', 'Australia', -37.8136, 144.9631),
    City('Kuala Lumpur', 'کوالالمپور', 'Malaysia', 3.1390, 101.6869),
  ];

  /// The listed city within [maxKm] of the point, if any.
  static City? nearest(double lat, double lng, {double maxKm = 60}) {
    City? best;
    var bestD = double.infinity;
    for (final c in all) {
      final d = PrayerCalc.distanceKm(lat, lng, c.lat, c.lng);
      if (d < bestD) {
        bestD = d;
        best = c;
      }
    }
    return bestD <= maxKm ? best : null;
  }
}

import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../../core/constants/storage_keys.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/prayer_calc.dart';
import 'cities.dart';

/// Result of a GPS attempt.
enum LocateResult { ok, serviceOff, denied, deniedForever, failed }

/// Saved location used by prayer times and qibla. Can follow the device
/// GPS automatically, or keep a city / coordinates the user picked.
class LocationService extends GetxService {
  final RxnDouble lat = RxnDouble();
  final RxnDouble lng = RxnDouble();
  final RxString label = ''.obs;

  /// 'gps' when set from the device, 'manual' when picked by the user.
  final RxString source = 'manual'.obs;

  /// Follow the device location automatically.
  final RxBool auto = true.obs;
  final RxBool detecting = false.obs;
  final Rx<LocateResult?> lastResult = Rx<LocateResult?>(null);

  static const _sourceKey = 'prayer_loc_source';
  static const _autoKey = 'prayer_loc_auto';
  static const _askedKey = 'prayer_loc_asked';

  SettingsService get _s => Get.find<SettingsService>();

  LocationService init() {
    final p = _s.prefs;
    lat.value = p.getDouble(StorageKeys.prayerLat);
    lng.value = p.getDouble(StorageKeys.prayerLng);
    label.value = p.getString(StorageKeys.prayerCity) ?? '';
    source.value = p.getString(_sourceKey) ?? 'manual';
    auto.value = p.getBool(_autoKey) ?? true;
    return this;
  }

  bool get hasLocation => lat.value != null && lng.value != null;

  /// Whether the app has already shown the location permission prompt once.
  bool get askedBefore => _s.prefs.getBool(_askedKey) ?? false;

  Future<void> setAuto(bool v) async {
    auto.value = v;
    await _s.prefs.setBool(_autoKey, v);
  }

  Future<void> save(
    double la,
    double lo,
    String name, {
    String from = 'manual',
  }) async {
    lat.value = la;
    lng.value = lo;
    label.value = name;
    source.value = from;
    final p = _s.prefs;
    await p.setDouble(StorageKeys.prayerLat, la);
    await p.setDouble(StorageKeys.prayerLng, lo);
    await p.setString(StorageKeys.prayerCity, name);
    await p.setString(_sourceKey, from);
  }

  /// Picks a city from the built-in list and stops following GPS.
  Future<void> pickCity(City c) async {
    await setAuto(false);
    await save(c.lat, c.lng, c.name);
  }

  static String labelFor(double la, double lo) {
    final c = Cities.nearest(la, lo);
    return c?.name ?? '${la.toStringAsFixed(3)}, ${lo.toStringAsFixed(3)}';
  }

  /// Whether location permission is already granted (no prompt).
  Future<bool> hasPermission() async {
    try {
      final p = await Geolocator.checkPermission();
      return p == LocationPermission.always ||
          p == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  /// Uses the device GPS. When [prompt] is false it never shows the
  /// permission dialog. Never throws.
  Future<LocateResult> detect({bool prompt = true}) async {
    if (detecting.value) return lastResult.value ?? LocateResult.failed;
    detecting.value = true;
    try {
      final r = await _detect(prompt);
      lastResult.value = r;
      return r;
    } finally {
      detecting.value = false;
    }
  }

  Future<LocateResult> _detect(bool prompt) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocateResult.serviceOff;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && prompt) {
        await _s.prefs.setBool(_askedKey, true);
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        return LocateResult.deniedForever;
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.unableToDetermine) {
        return LocateResult.denied;
      }
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 20),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) return LocateResult.failed;
      final moved =
          !hasLocation ||
          PrayerCalc.distanceKm(
                lat.value!,
                lng.value!,
                pos.latitude,
                pos.longitude,
              ) >
              1 ||
          source.value != 'gps';
      if (moved) {
        await save(
          pos.latitude,
          pos.longitude,
          labelFor(pos.latitude, pos.longitude),
          from: 'gps',
        );
      }
      await setAuto(true);
      return LocateResult.ok;
    } catch (_) {
      return LocateResult.failed;
    }
  }

  static String messageFor(LocateResult r) => switch (r) {
    LocateResult.ok => 'Location updated'.tr,
    LocateResult.serviceOff => 'Location is turned off on this device.'.tr,
    LocateResult.denied => 'Location permission was not granted.'.tr,
    LocateResult.deniedForever =>
      'Location permission is blocked. Allow it in system settings, or pick a city.'
          .tr,
    LocateResult.failed => 'Could not get your location.'.tr,
  };

  Future<void> openSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {}
  }
}

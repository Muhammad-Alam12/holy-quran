import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../../core/constants/storage_keys.dart';
import '../../core/services/settings_service.dart';

/// Saved location used by prayer times and qibla.
class LocationService extends GetxService {
  final RxnDouble lat = RxnDouble();
  final RxnDouble lng = RxnDouble();
  final RxString label = ''.obs;

  SettingsService get _s => Get.find<SettingsService>();

  LocationService init() {
    final p = _s.prefs;
    lat.value = p.getDouble(StorageKeys.prayerLat);
    lng.value = p.getDouble(StorageKeys.prayerLng);
    label.value = p.getString(StorageKeys.prayerCity) ?? '';
    return this;
  }

  bool get hasLocation => lat.value != null && lng.value != null;

  Future<void> save(double la, double lo, String name) async {
    lat.value = la;
    lng.value = lo;
    label.value = name;
    final p = _s.prefs;
    await p.setDouble(StorageKeys.prayerLat, la);
    await p.setDouble(StorageKeys.prayerLng, lo);
    await p.setString(StorageKeys.prayerCity, name);
  }

  /// Uses the device GPS. Returns an error message, or null on success.
  Future<String?> detect() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return 'Location is turned off on this device.';
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return 'Location permission was not granted.';
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
        ),
      );
      await save(
        pos.latitude,
        pos.longitude,
        '${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)}',
      );
      return null;
    } catch (e) {
      return 'Could not get your location.';
    }
  }
}

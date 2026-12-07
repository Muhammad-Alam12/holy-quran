import 'dart:async';

import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'notification_service.dart';

/// Plays a sound choice once so the user can hear it in settings. Bundled
/// adhan files play in the app from Android res/raw through the
/// `shia_companion/sound` channel in MainActivity (v1.3.1: the same files
/// the notifications use, so the APK holds one copy); the phone's own
/// notification / alarm sounds are previewed with a test notification on
/// that sound's channel. Never throws (no audio plugin in tests).
class SoundPreview extends GetxService {
  /// Id of the preview notification (outside every scheduled range).
  static const previewNotificationId = 999998;

  /// Key of the sound now playing, or null.
  final RxnString playing = RxnString();

  static const _channel = MethodChannel('shia_companion/sound');
  bool _listening = false;

  void _listen() {
    if (_listening) return;
    _listening = true;
    try {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'complete') playing.value = null;
      });
    } catch (_) {}
  }

  static SoundPreview get to => Get.isRegistered<SoundPreview>()
      ? Get.find<SoundPreview>()
      : Get.put(SoundPreview(), permanent: true);

  Future<void> toggle(String key) async =>
      playing.value == key ? stop() : play(key);

  Future<void> play(String key) async {
    await stop();
    final s = AlarmSounds.byKey(key);
    playing.value = key;
    if (s.bundled) {
      try {
        _listen();
        final ok = await _channel.invokeMethod<bool>('play', {
          'raw': s.rawName,
        });
        if (ok != true && playing.value == key) playing.value = null;
      } catch (_) {
        // No platform side (tests, other platforms): nothing plays.
        playing.value = null;
      }
      return;
    }
    final n = Get.isRegistered<NotificationService>()
        ? Get.find<NotificationService>()
        : null;
    if (n == null) {
      playing.value = null;
      return;
    }
    await n.requestNotificationPermission();
    await n.showNow(
      s.label.tr,
      'Sound preview'.tr,
      NotificationService.channelForSound(key),
      id: previewNotificationId,
    );
    // A system sound plays once; the chip returns to "play" shortly after.
    Future<void>.delayed(const Duration(seconds: 4), () {
      if (playing.value == key) playing.value = null;
    });
  }

  Future<void> stop() async {
    final was = playing.value;
    playing.value = null;
    if (was == null) return;
    if (AlarmSounds.byKey(was).bundled) {
      try {
        await _channel.invokeMethod<bool>('stop');
      } catch (_) {}
    }
    if (Get.isRegistered<NotificationService>()) {
      await Get.find<NotificationService>().cancel(previewNotificationId);
    }
  }

  @override
  void onClose() {
    unawaited(_channel.invokeMethod<bool>('stop').catchError((_) => null));
    super.onClose();
  }
}

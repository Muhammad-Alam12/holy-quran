import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:get/get.dart';

import 'notification_service.dart';

/// Plays a sound choice once so the user can hear it in settings. Bundled
/// adhan files play in the app (assets/audio); the phone's own
/// notification / alarm sounds are previewed with a test notification on
/// that sound's channel. Never throws (no audio plugin in tests).
class SoundPreview extends GetxService {
  /// Id of the preview notification (outside every scheduled range).
  static const previewNotificationId = 999998;

  /// Key of the sound now playing, or null.
  final RxnString playing = RxnString();
  AudioPlayer? _player;
  StreamSubscription<void>? _done;

  static SoundPreview get to => Get.isRegistered<SoundPreview>()
      ? Get.find<SoundPreview>()
      : Get.put(SoundPreview(), permanent: true);

  Future<void> toggle(String key) async =>
      playing.value == key ? stop() : play(key);

  Future<void> play(String key) async {
    await stop();
    final s = AlarmSounds.byKey(key);
    playing.value = key;
    if (s.asset != null) {
      try {
        final p = _player ??= AudioPlayer();
        _done ??= p.onPlayerComplete.listen((_) => playing.value = null);
        await p.play(AssetSource(s.asset!));
      } catch (_) {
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
    try {
      await _player?.stop();
    } catch (_) {}
    if (Get.isRegistered<NotificationService>()) {
      await Get.find<NotificationService>().cancel(previewNotificationId);
    }
  }

  @override
  void onClose() {
    _done?.cancel();
    _player?.dispose();
    super.onClose();
  }
}

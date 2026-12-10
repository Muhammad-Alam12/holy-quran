import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../constants/app_info.dart';
import '../services/ads_service.dart';
import '../services/remote_config_service.dart';
import '../theme/app_colors.dart';
import 'ad_slots.dart';

/// v1.6 "Donate now": no payment in the app. The button opens the user's
/// e-mail app with a message to the developer, who replies with the ways
/// to support. Shown only while `donate_enabled` is true in Firebase
/// Remote Config (`donate_email` and `donate_message` are optional).
class Donate {
  Donate._();

  static const _intents = MethodChannel('shia_companion/intents');

  static bool get enabled =>
      remoteConfig()?.getBool(RcKeys.donateEnabled) ?? false;

  static String get email {
    final e = remoteConfig()?.getString(RcKeys.donateEmail) ?? '';
    return e.contains('@') ? e : AppLinks.contactEmail;
  }

  /// Optional text from Firebase shown on the card; the built-in line
  /// otherwise.
  static String get message {
    final m = remoteConfig()?.getString(RcKeys.donateMessage) ?? '';
    return m.isNotEmpty
        ? m
        : '@app is free. If it benefits you, you can support its upkeep and new content.'
              .trParams({'app': AppInfo.name});
  }

  /// Opens the e-mail app; copies the address when there is none.
  static Future<void> writeEmail() async {
    final to = email;
    adsService()?.suppressAppOpen();
    bool ok;
    try {
      ok =
          await _intents.invokeMethod<bool>('email', {
            'to': to,
            'subject': 'I would like to support @app'.trParams({
              'app': AppInfo.name,
            }),
            'body': [
              'Assalamu alaikum,'.tr,
              'I would like to donate to support @app (version @version). Please tell me how I can send my support.'
                  .trParams({'app': AppInfo.name, 'version': AppInfo.version}),
              'JazakAllah'.tr,
            ].join('\n\n'),
          }) ??
          false;
    } on PlatformException {
      ok = false;
    } on MissingPluginException {
      ok = false;
    }
    if (!ok) {
      await Clipboard.setData(ClipboardData(text: to));
      Get.snackbar(
        'Copied'.tr,
        to,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
    }
  }
}

/// Card for the Home screen; nothing at all while donate is off.
class DonateCard extends StatelessWidget {
  const DonateCard({super.key});

  @override
  Widget build(BuildContext context) {
    final rc = remoteConfig();
    if (rc == null) return const SizedBox.shrink();
    return Obx(() {
      rc.revision.value;
      if (!Donate.enabled) return const SizedBox.shrink();
      final theme = Theme.of(context);
      final dark = theme.brightness == Brightness.dark;
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Container(
          key: const Key('donate-card'),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                AppColors.accent.withValues(alpha: dark ? 0.26 : 0.24),
                AppColors.accent.withValues(alpha: dark ? 0.08 : 0.06),
              ],
            ),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.6)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.goldLight, AppColors.accent],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: Color(0xFF3B2A05),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Support @app'.trParams({'app': AppInfo.name}),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(Donate.message, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: dark ? AppColors.accent : AppColors.goldDeep,
                  foregroundColor: dark
                      ? const Color(0xFF3B2A05)
                      : Colors.white,
                ),
                icon: const Icon(Icons.mail_outline_rounded),
                label: Text('Donate now'.tr),
                onPressed: Donate.writeEmail,
              ),
              // v1.6: or support by watching a rewarded ad (rewarded_support).
              const RewardedSupportButton(),
            ],
          ),
        ),
      );
    });
  }
}

/// Settings / About entry; nothing while donate is off.
class DonateTile extends StatelessWidget {
  const DonateTile({super.key});

  @override
  Widget build(BuildContext context) {
    final rc = remoteConfig();
    if (rc == null) return const SizedBox.shrink();
    return Obx(() {
      rc.revision.value;
      if (!Donate.enabled) return const SizedBox.shrink();
      return ListTile(
        leading: const Icon(Icons.favorite_rounded, color: AppColors.accent),
        title: Text('Donate now'.tr),
        subtitle: Text('Write to the developer to support the app'.tr),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: Donate.writeEmail,
      );
    });
  }
}

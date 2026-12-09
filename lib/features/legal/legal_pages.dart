import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_info.dart';
import '../../core/services/app_remote_config.dart';
import '../../core/i18n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/ui_kit.dart';

/// A heading and its paragraphs on an information page.
class InfoSection {
  const InfoSection(this.heading, this.paragraphs);
  final String heading;
  final List<String> paragraphs;
}

/// Shared layout of the legal / information pages: title, "last updated"
/// line and titled cards of plain paragraphs.
class InfoPage extends StatelessWidget {
  const InfoPage({
    super.key,
    required this.title,
    required this.sections,
    this.intro,
    this.footer,
  });

  final String title;
  final String? intro;
  final List<InfoSection> sections;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          if (intro != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Text(intro!, style: theme.textTheme.bodyMedium),
            ),
          for (final s in sections)
            SectionCard(
              title: s.heading,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              children: [
                for (var i = 0; i < s.paragraphs.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Text(s.paragraphs[i], style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ?footer,
        ],
      ),
    );
  }
}

/// v1.6: the public web copy of a policy (its address is set in Firebase
/// Remote Config, with the GitHub copy as default), selectable to copy.
Widget _online(String key) => Padding(
  padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
  child: SelectableText(
    'Online version: @url'.trParams({'url': AppRemoteConfig.url(key)}),
    key: Key('online-$key'),
  ),
);

/// "Last updated" line shared by the policy pages.
String _updated() =>
    'Last updated: @date'.trParams({'date': '9 December 2026'.tr});

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final email = AppInfo.contactEmail;
    return InfoPage(
      title: 'Privacy Policy'.tr,
      intro: _updated(),
      footer: _online(AppRemoteConfig.kPrivacyUrl),
      sections: [
        InfoSection('In short'.tr, [
          '@app works offline and has no account. It shows ads from Google AdMob, which uses the internet and your device\'s advertising ID (see Ads below). Apart from ads and the optional AI chat (Ask Noor), nothing is sent over the internet, and your own data never goes to the developer.'
              .trParams({'app': L10n.appName}),
        ]),
        InfoSection('What is saved on your phone'.tr, [
          'The app saves your settings (language, theme, fonts, prayer and reminder choices), your Quran bookmarks and last read position, favourite and recent duas, saved library items and tasbeeh counts. They are stored only on your phone and are deleted when you uninstall the app or clear its data.'
              .tr,
        ]),
        InfoSection('Location'.tr, [
          'Location is optional. If you allow it, the app reads your position from the phone\'s location service to calculate prayer times and the Qibla direction, and saves the coordinates (or the city you chose) on your phone. You can pick a city or type coordinates instead.'
              .tr,
          'The location service itself is part of your phone\'s system (on most Android phones, Google Play services) and follows its own privacy terms.'
              .tr,
        ]),
        InfoSection('Compass sensors'.tr, [
          'The Qibla compass reads the phone\'s magnetometer and accelerometer while the Qibla screen is open. These readings are not stored.'
              .tr,
        ]),
        InfoSection('Notifications and alarms'.tr, [
          'The notification, exact alarm, start-up and vibration permissions are used only to show the azan alerts and reminders you turn on at the right time, including after the phone restarts.'
              .tr,
        ]),
        InfoSection('Internet'.tr, [
          'All Quran, dua and library texts are bundled inside the app and work offline. The app uses the internet only for ads and their settings (Google AdMob and Firebase Remote Config) and for the optional AI chat (Ask Noor).'
              .tr,
        ]),
        InfoSection('Ads'.tr, [
          'The app shows ads from Google AdMob. To show and measure them, Google may collect your device\'s advertising ID, IP address, approximate location and how you interact with ads, under Google\'s privacy policy (policies.google.com/privacy). Users in the EEA, the UK and Switzerland are asked for consent first, and can change it any time in Settings > Privacy & ad choices. You can reset or delete your advertising ID in your phone\'s Google settings.'
              .tr,
          'Which ads appear, and how often, is set remotely through Google Firebase Remote Config, which receives a basic app instance ID and the app version. No ads are shown in the Quran reader.'
              .tr,
        ]),
        InfoSection('AI chat (optional)'.tr, [
          'If you use Ask Noor, the question you type, the recent messages of that chat and short matching texts from the app (for example the ayah you asked about) are sent to Groq (groq.com) to produce the answer, using the Groq API key you enter. Groq\'s privacy policy applies to that request. Your key and your chat history are stored only on your phone, and you can clear the chat at any time.'
              .tr,
        ]),
        InfoSection('Sharing and contact'.tr, [
          'When you share or copy a text, or write to us from Contact Us, the text is passed to the app you choose (for example your email or messaging app). That app\'s own privacy policy applies.'
              .tr,
        ]),
        InfoSection('Children'.tr, [
          'The app is not directed at children under 13 and the developer collects no personal information from anyone. Ads are limited to content suitable for general audiences with parental guidance.'
              .tr,
        ]),
        InfoSection('Changes and questions'.tr, [
          'If this policy changes, the new version is included in an app update. Questions about privacy: @email'
              .trParams({'email': email}),
        ]),
      ],
    );
  }
}

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) => InfoPage(
    title: 'Terms and Conditions'.tr,
    intro: _updated(),
    footer: _online(AppRemoteConfig.kTermsUrl),
    sections: [
      InfoSection('Use of the app'.tr, [
        'By using @app you agree to these terms. The app is free for personal religious and educational use.'
            .trParams({'app': L10n.appName}),
      ]),
      InfoSection('Calculated times and dates'.tr, [
        'Prayer times, the Qibla direction and Hijri dates are calculated and can differ from local announcements. For acts of worship, follow your marja and your local mosque or centre.'
            .tr,
      ]),
      InfoSection('Religious texts'.tr, [
        'Religious texts are reproduced from the sources named in the Disclaimer, under their licences. Please respect those licences when you share or reuse them.'
            .tr,
      ]),
      InfoSection('Ads'.tr, [
        'The app is free and is supported by ads from Google AdMob. Ads come from Google and advertisers, not from the developer, and showing them is not an endorsement. No ads are shown in the Quran reader.'
            .tr,
      ]),
      InfoSection('No warranty'.tr, [
        'The app is provided “as is”, without warranty of any kind. The developer is not liable for any loss arising from its use, including alerts that are missed or late.'
            .tr,
      ]),
      InfoSection('Changes'.tr, [
        'These terms may be updated in a future version of the app.'.tr,
      ]),
    ],
  );
}

class DisclaimerPage extends StatelessWidget {
  const DisclaimerPage({super.key});

  @override
  Widget build(BuildContext context) => InfoPage(
    title: 'Disclaimer'.tr,
    sections: [
      InfoSection('Purpose'.tr, [
        'This app is a reading and reminder aid. It is not a source of religious rulings (fatwa).'
            .tr,
      ]),
      InfoSection('Translations'.tr, [
        'The Quran translations are published translations: English by Saheeh International and Urdu by Abul A\'la Maududi.'
            .tr,
        'Some Urdu translations of duas and ziyarat were generated for this app (app-generated or machine translation). They are labelled in the reader and should be checked against published sources before you rely on them.'
            .tr,
      ]),
      InfoSection('Sources and licences'.tr, [
        'Quran text: quran-json v3.1.2 (Uthmani text from quranenc.com). Quran translations: English by Saheeh International and Urdu by Abul A\'la Maududi, with the transliteration, from Tanzil.net (https://tanzil.net/trans/). Tanzil terms: for non-commercial use only, with credit to Tanzil.net, and the text must not be modified. The CC BY-SA 4.0 licence of quran-json covers that data set, not these translations.'
            .tr,
        'Duas and ziyarat: Ahlul Bayt Treasures (MIT licence) and the duas.pro Shia Duas API. The attribution and source book of each text are shown in the reader.'
            .tr,
        'Nahj al-Balagha and al-Kafi: ThaqalaynData (CC0).'.tr,
        'A\'mal of the months: Mafatih al-Jinan (Shaykh Abbas Qummi), Arabic and the Urdu translation of Allama Riaz Hussain Najafi et al. as published on mafatih.duas.co; the English summaries were written for this app.'
            .tr,
        'Adhan recording: "Adhan of Master Hussein Sobhdel" by Hussein Sobhdel (uploaded by Koorosh Orooj), Wikimedia Commons (https://commons.wikimedia.org/wiki/File:اذان_حسین_صبحدل.webm), licensed CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). Shortened, converted to Ogg Vorbis and loudness-normalised for this app; the changed files are shared under the same licence.'
            .tr,
        'Biographies and the calendar: en.wikishia.net, duas.org and al-islam.org.'
            .tr,
        'Fonts: SIL Open Font License 1.1 (Amiri, Noto, Gulzar, Scheherazade New, Roboto, Inter, Poppins, Lato, Merriweather).'
            .tr,
      ]),
      InfoSection('Paras and dates'.tr, [
        'Para (juz) boundaries follow the Tanzil (Hafs) division; some printed mushafs begin a few paras an ayah earlier or later.'
            .tr,
        'Hijri dates are calculated (Umm al-Qura) and can be adjusted in Settings for local moon sighting.'
            .tr,
      ]),
    ],
  );
}

/// Contact Us: the developer's e-mail, with "write e-mail" (opens the
/// phone's e-mail app) and "copy".
class ContactPage extends StatelessWidget {
  const ContactPage({super.key});

  static const _intents = MethodChannel('shia_companion/intents');

  static Future<void> copyEmail() async {
    await Clipboard.setData(const ClipboardData(text: AppInfo.contactEmail));
    Get.snackbar(
      'Copied'.tr,
      AppInfo.contactEmail,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  /// Opens the e-mail app; copies the address when none is available.
  static Future<void> writeEmail() async {
    bool ok;
    try {
      ok =
          await _intents.invokeMethod<bool>('email', {
            'to': AppInfo.contactEmail,
            'subject': '@app @version'.trParams({
              'app': AppInfo.name,
              'version': AppInfo.version,
            }),
          }) ??
          false;
    } on PlatformException {
      ok = false;
    } on MissingPluginException {
      ok = false;
    }
    if (!ok) await copyEmail();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Contact Us'.tr)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            'Suggestions, corrections to a text or translation, or a problem with the app: please write to us.'
                .tr,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Row(
              children: [
                Icon(
                  Icons.mail_outline_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SelectableText(
                    AppInfo.contactEmail,
                    key: const Key('contact-email'),
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: 'Write an e-mail'.tr,
            icon: Icons.send_rounded,
            onPressed: writeEmail,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Copy e-mail address'.tr,
            icon: Icons.copy_rounded,
            secondary: true,
            onPressed: copyEmail,
          ),
          const SizedBox(height: 14),
          Text(
            'When reporting a text, please mention its name and the line, and the app version (@version).'
                .trParams({'version': AppInfo.version}),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Opens the system share sheet with a short message and the download link.
Future<void> shareApp() => SharePlus.instance.share(
  ShareParams(
    text: '@app: Holy Quran, duas, ziyarat, prayer times and Qibla, offline. Download: @url'
        .trParams({
          // Both scripts, so the name can be found whatever the reader uses.
          'app': '${AppInfo.name} (${AppInfo.nameArabic})',
          'url': AppInfo.downloadUrl,
        }),
  ),
);

/// "0.2.9 (build 9)".
String appVersionLabel() => '@version (build @build)'.trParams({
  'version': AppInfo.version,
  'build': '${AppInfo.buildNumber}',
});

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('About'.tr)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          HeroPanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const TawallaMark(size: 84),
                const SizedBox(height: 10),
                Text(
                  L10n.appName,
                  key: const Key('about-name'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppInfo.nameMeaning.tr,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.goldLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  appVersionLabel(),
                  key: const Key('about-version'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'A free, offline companion for Shia Muslims: the Holy Quran with English and Urdu translations, duas, ziyarat, Sahifa Sajjadiya, Nahj al-Balagha and al-Kafi, the Islamic calendar, the 14 Masumeen (a.s.), prayer times, Qibla and tasbeeh.'
                .tr,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Developer: @name'.trParams({'name': 'Muhammad Alam'.tr}),
            style: theme.textTheme.bodySmall,
          ),
          const AboutLinks(includeAbout: false),
        ],
      ),
    );
  }
}

/// The About & legal links, used in Settings and on the About page.
class AboutLinks extends StatelessWidget {
  const AboutLinks({super.key, this.includeAbout = true});
  final bool includeAbout;

  @override
  Widget build(BuildContext context) {
    Widget link(IconData icon, String title, VoidCallback onTap, Key key) =>
        ListTile(
          key: key,
          leading: Icon(icon),
          title: Text(title),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        );
    return SectionCard(
      title: 'About & legal'.tr,
      icon: Icons.info_outline_rounded,
      children: [
        if (includeAbout)
          link(
            Icons.info_outline_rounded,
            'About'.tr,
            () => Get.to(() => const AboutPage()),
            const Key('link-about'),
          ),
        link(
          Icons.privacy_tip_outlined,
          'Privacy Policy'.tr,
          () => Get.to(() => const PrivacyPolicyPage()),
          const Key('link-privacy'),
        ),
        link(
          Icons.gavel_rounded,
          'Terms and Conditions'.tr,
          () => Get.to(() => const TermsPage()),
          const Key('link-terms'),
        ),
        link(
          Icons.report_gmailerrorred_rounded,
          'Disclaimer'.tr,
          () => Get.to(() => const DisclaimerPage()),
          const Key('link-disclaimer'),
        ),
        link(
          Icons.mail_outline_rounded,
          'Contact Us'.tr,
          () => Get.to(() => const ContactPage()),
          const Key('link-contact'),
        ),
        ListTile(
          key: const Key('link-share'),
          leading: const Icon(Icons.share_rounded),
          title: Text('Share App'.tr),
          onTap: shareApp,
        ),
        ListTile(
          key: const Key('app-version'),
          leading: const Icon(Icons.verified_outlined),
          title: Text('App Version'.tr),
          subtitle: Text(appVersionLabel()),
        ),
      ],
    );
  }
}

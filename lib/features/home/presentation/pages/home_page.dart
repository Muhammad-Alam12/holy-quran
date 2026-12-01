import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/settings_service.dart';
import '../controllers/home_controller.dart';
import '../widgets/continue_reading_card.dart';
import '../widgets/daily_ayah_card.dart';
import '../widgets/date_header.dart';
import '../widgets/quick_access_grid.dart';
import '../widgets/upcoming_features_card.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shia Companion'),
        actions: [
          Obx(() {
            final isDark = settings.themeMode.value == ThemeMode.dark ||
                (settings.themeMode.value == ThemeMode.system &&
                    MediaQuery.platformBrightnessOf(context) ==
                        Brightness.dark);
            return IconButton(
              tooltip: isDark ? 'Light theme' : 'Dark theme',
              icon: Icon(isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded),
              onPressed: () => settings
                  .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
            );
          }),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                const DateHeader(),
                const SizedBox(height: 16),
                const ContinueReadingCard(),
                const SizedBox(height: 20),
                Text('Quick access',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                const QuickAccessGrid(),
                const SizedBox(height: 20),
                const DailyAyahCard(),
                const SizedBox(height: 16),
                const UpcomingFeaturesCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

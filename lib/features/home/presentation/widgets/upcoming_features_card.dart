import 'package:flutter/material.dart';

/// Honest placeholders for dashboard sections that need verified content
/// (events, daily dua, prayer times). No sample data is shown.
class UpcomingFeaturesCard extends StatelessWidget {
  const UpcomingFeaturesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(IconData icon, String title, String phase) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: theme.textTheme.bodyMedium)),
              Text(phase,
                  style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.5))),
            ],
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Coming to your dashboard',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            row(Icons.volunteer_activism_outlined, 'Daily dua', 'Phase 2'),
            row(Icons.event_outlined, 'Current & next Islamic event',
                'Phase 3'),
            row(Icons.access_time_outlined, 'Prayer times (Ja\'fari)',
                'Phase 4'),
          ],
        ),
      ),
    );
  }
}

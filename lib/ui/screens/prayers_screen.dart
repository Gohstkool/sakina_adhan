import 'package:material_ui/material_ui.dart';

import '../../core/prayer_calculator.dart';
import '../../models/app_settings.dart';
import '../../state/sakina_controller.dart';

class PrayersScreen extends StatelessWidget {
  const PrayersScreen({
    super.key,
    required this.controller,
  });

  final SakinaController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final next = controller.nextPrayer;
    final schedule = controller.todaySchedule;
    final settings = controller.settings;
    final city = controller.currentCity;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        // Next Prayer Hero Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                scheme.primary,
                scheme.primary.withValues(alpha: 0.82),
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: scheme.onPrimary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        city.displayName,
                        style: TextStyle(
                          color: scheme.onPrimary.withValues(alpha: 0.92),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  FilledButton.tonalIcon(
                    onPressed: controller.toggleGlobalMute,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.onPrimary.withValues(alpha: 0.18),
                      foregroundColor: scheme.onPrimary,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: Icon(
                      settings.globalMuted
                          ? Icons.notifications_off
                          : Icons.notifications_active,
                      size: 16,
                    ),
                    label: Text(settings.globalMuted ? 'مكتوم مؤقتاً' : 'الأذان مفعل'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الصلاة القادمة',
                        style: TextStyle(
                          color: scheme.onPrimary.withValues(alpha: 0.82),
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        next.prayer.arabicName,
                        style: TextStyle(
                          color: scheme.onPrimary,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'الموعد: ${formatArabicTime(next.time)}',
                        style: TextStyle(
                          color: scheme.onPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'الوقت المتبقي',
                        style: TextStyle(
                          color: scheme.onPrimary.withValues(alpha: 0.82),
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        formatCountdown(next.remaining),
                        style: TextStyle(
                          color: scheme.onPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: next.progress,
                  minHeight: 7,
                  backgroundColor: scheme.onPrimary.withValues(alpha: 0.22),
                  valueColor: AlwaysStoppedAnimation<Color>(scheme.onPrimary),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Quick Action Bar
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: controller.triggerGentleDhikrNow,
                icon: const Icon(Icons.auto_awesome, size: 18),
                label: const Text('ذكر سريع الآن'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => controller
                    .setFloatingClockEnabled(!settings.floatingClockEnabled),
                icon: Icon(
                  settings.floatingClockEnabled
                      ? Icons.access_time_filled
                      : Icons.access_time,
                  size: 18,
                ),
                label: Text(
                  settings.floatingClockEnabled
                      ? 'إخفاء الزر العائم'
                      : 'إظهار الزر العائم',
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),
        Text(
          'مواقيت اليوم (${settings.calculationMethod.arabicName})',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),

        // Prayer Time Rows
        ...schedule.allEntries.map((entry) {
          final isNext = entry.id == next.prayer && entry.id.isObligatory;
          final alertMode =
              settings.alertModes[entry.id] ?? PrayerAlertMode.fullAdhan;

          return Card(
            elevation: isNext ? 2 : 0,
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isNext ? scheme.primary : scheme.outlineVariant,
                width: isNext ? 1.8 : 1,
              ),
            ),
            color: isNext
                ? scheme.secondaryContainer.withValues(alpha: 0.55)
                : scheme.surfaceContainerLow,
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Icon(
                _iconForPrayer(entry.id),
                color: isNext ? scheme.primary : scheme.onSurfaceVariant,
              ),
              title: Text(
                entry.id.arabicName,
                style: TextStyle(
                  fontWeight: isNext ? FontWeight.bold : FontWeight.w600,
                ),
              ),
              subtitle: isNext
                  ? Text(
                      'الصلاة القادمة',
                      style: TextStyle(color: scheme.primary, fontSize: 12),
                    )
                  : null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatArabicTime(entry.time),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  if (entry.id.isObligatory) ...[
                    const SizedBox(width: 10),
                    ActionChip(
                      onPressed: () =>
                          controller.cyclePrayerAlertMode(entry.id),
                      avatar: Icon(
                        _iconForAlertMode(alertMode),
                        size: 16,
                      ),
                      label: Text(
                        alertMode.arabicLabel,
                        style: const TextStyle(fontSize: 12),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  IconData _iconForPrayer(PrayerId id) {
    switch (id) {
      case PrayerId.fajr:
        return Icons.nights_stay_outlined;
      case PrayerId.sunrise:
        return Icons.wb_twilight;
      case PrayerId.dhuhr:
        return Icons.wb_sunny_outlined;
      case PrayerId.asr:
        return Icons.wb_cloudy_outlined;
      case PrayerId.maghrib:
        return Icons.brightness_6_outlined;
      case PrayerId.isha:
        return Icons.dark_mode_outlined;
    }
  }

  IconData _iconForAlertMode(PrayerAlertMode mode) {
    switch (mode) {
      case PrayerAlertMode.fullAdhan:
        return Icons.volume_up;
      case PrayerAlertMode.gentleTone:
        return Icons.notifications_none;
      case PrayerAlertMode.silent:
        return Icons.volume_off;
    }
  }
}

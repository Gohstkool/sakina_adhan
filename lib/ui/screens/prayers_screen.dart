import 'package:material_ui/material_ui.dart';

import '../../core/prayer_calculator.dart';
import '../../data/audio_library_data.dart';
import '../../models/alarm_models.dart';
import '../../models/app_settings.dart';
import '../../models/audio_track.dart';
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
                    label: Text(
                      settings.globalMuted ? 'مكتوم مؤقتاً' : 'الأذان مفعل',
                    ),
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
                label: const Text('ذكر صوتي الآن'),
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
          'منبه دخول الأذان لكل صلاة (منفصل عن أذكار الصلاة)',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),

        // Prayer Time Rows with Independent Adhan Voice Selection
        ...schedule.allEntries.map((entry) {
          final isNext = entry.id == next.prayer && entry.id.isObligatory;
          final cfg = settings.adhanConfigs[entry.id] ??
              defaultAdhanConfigs()[PrayerId.dhuhr]!;
          final track = controller.trackById(cfg.audioId);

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
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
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
              subtitle: entry.id.isObligatory
                  ? Text(
                      cfg.enabled
                          ? '${track.titleAr}${cfg.preAdhanEnabled ? " • قبلها بـ ${cfg.preAdhanMinutes}د" : ""}'
                          : 'منبه الأذان متوقف لهذه الصلاة',
                      style: TextStyle(
                        color: isNext
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    )
                  : const Text('وقت الشروق', style: TextStyle(fontSize: 12)),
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
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: () =>
                          _openPrayerAdhanDialog(context, entry.id, cfg),
                      icon: Icon(
                        cfg.enabled ? Icons.volume_up : Icons.volume_off,
                        color: cfg.enabled ? scheme.primary : scheme.outline,
                      ),
                      tooltip: 'تخصيص صوت أذان ${entry.id.arabicName}',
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

  void _openPrayerAdhanDialog(
    BuildContext context,
    PrayerId prayer,
    PrayerAdhanConfig current,
  ) {
    final adhanTracks = controller.tracksForCategory(AudioCategory.adhan);
    final preTracks = controller.allAudioTracks
        .where((t) => t.category != AudioCategory.adhan)
        .toList();

    var enabled = current.enabled;
    var audioId = adhanTracks.any((t) => t.id == current.audioId)
        ? current.audioId
        : adhanTracks.first.id;
    var preEnabled = current.preAdhanEnabled;
    var preMinutes = current.preAdhanMinutes;
    var preAudioId = preTracks.any((t) => t.id == current.preAdhanAudioId)
        ? current.preAdhanAudioId
        : preTracks.first.id;
    var volume = current.volume;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: Text('تخصيص أذان صلاة ${prayer.arabicName}'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('تفعيل منبه دخول الأذان'),
                        value: enabled,
                        onChanged: (v) => setModalState(() => enabled = v),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: audioId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'صوت المؤذن لهذه الصلاة',
                          border: OutlineInputBorder(),
                        ),
                        items: adhanTracks
                            .map((t) => DropdownMenuItem(
                                  value: t.id,
                                  child: Text(
                                    t.titleAr,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => audioId = v);
                        },
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => controller.playTrack(
                          controller.trackById(audioId),
                          volume: volume,
                        ),
                        icon: const Icon(Icons.play_arrow, size: 18),
                        label: const Text('تجربة صوت الأذان المختار'),
                      ),
                      const SizedBox(height: 10),
                      Text('مستوى الصوت: ${(volume * 100).round()}%'),
                      Slider(
                        value: volume,
                        min: 0.2,
                        max: 1.0,
                        onChanged: (v) => setModalState(() => volume = v),
                      ),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('تنبيه مستقل قبل الأذان'),
                        value: preEnabled,
                        onChanged: (v) => setModalState(() => preEnabled = v),
                      ),
                      if (preEnabled) ...[
                        Text('قبل الأذان بـ $preMinutes دقيقة'),
                        Slider(
                          value: preMinutes.toDouble(),
                          min: 3,
                          max: 30,
                          divisions: 27,
                          onChanged: (v) =>
                              setModalState(() => preMinutes = v.round()),
                        ),
                        DropdownButtonFormField<String>(
                          initialValue: preAudioId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'صوت التنبيه قبل الأذان',
                            border: OutlineInputBorder(),
                          ),
                          items: preTracks
                              .map((t) => DropdownMenuItem(
                                    value: t.id,
                                    child: Text(
                                      t.titleAr,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => preAudioId = v);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      controller.stopAudio();
                      Navigator.of(dialogCtx).pop();
                    },
                    child: const Text('إلغاء'),
                  ),
                  FilledButton(
                    onPressed: () {
                      controller.stopAudio();
                      controller.updatePrayerAdhanConfig(
                        prayer,
                        current.copyWith(
                          enabled: enabled,
                          audioId: audioId,
                          volume: volume,
                          preAdhanEnabled: preEnabled,
                          preAdhanMinutes: preMinutes,
                          preAdhanAudioId: preAudioId,
                        ),
                      );
                      Navigator.of(dialogCtx).pop();
                    },
                    child: const Text('حفظ'),
                  ),
                ],
              ),
            );
          },
        );
      },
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
}

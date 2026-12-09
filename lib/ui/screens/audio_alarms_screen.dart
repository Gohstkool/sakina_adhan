import 'package:material_ui/material_ui.dart';

import '../../models/alarm_models.dart';
import '../../models/app_settings.dart';
import '../../models/audio_track.dart';
import '../../state/sakina_controller.dart';

/// Dedicated screen hosting the two separate audio reminder systems:
/// 1) Independent Prayer-Time Audio Adhkar (separate from Adhan entry)
/// 2) Multiple Custom Repeating & Scheduled Audio Dhikr Alarms
class AudioAlarmsScreen extends StatefulWidget {
  const AudioAlarmsScreen({
    super.key,
    required this.controller,
  });

  final SakinaController controller;

  @override
  State<AudioAlarmsScreen> createState() => _AudioAlarmsScreenState();
}

class _AudioAlarmsScreenState extends State<AudioAlarmsScreen> {
  int _sectionIndex = 0; // 0 = Repeating Dhikr Alarms, 1 = Prayer-Time Audio Adhkar

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        // Section Switcher
        SegmentedButton<int>(
          segments: const [
            ButtonSegment<int>(
              value: 0,
              icon: Icon(Icons.repeat, size: 18),
              label: Text('منبهات الأذكار المتكررة'),
            ),
            ButtonSegment<int>(
              value: 1,
              icon: Icon(Icons.mosque_outlined, size: 18),
              label: Text('أذكار وقت الصلاة'),
            ),
          ],
          selected: {_sectionIndex},
          onSelectionChanged: (set) => setState(() => _sectionIndex = set.first),
        ),
        const SizedBox(height: 14),
        if (_sectionIndex == 0)
          _buildRepeatingDhikrSection(context)
        else
          _buildPrayerTimeAdhkarSection(context),
      ],
    );
  }

  // ===========================================================================
  // SECTION A: Multiple Repeating & Scheduled Audio Dhikr Alarms
  // ===========================================================================
  Widget _buildRepeatingDhikrSection(BuildContext context) {
    final alarms = widget.controller.settings.dhikrAudioAlarms;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          color: scheme.secondaryContainer.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.notifications_active_outlined, color: scheme.primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'أضف أي عدد من منبهات الأذكار الصوتية، واختر الذكر والصوت والتكرار وساعات العمل التي تناسبك.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: () => _openDhikrAlarmDialog(context),
          icon: const Icon(Icons.add_alarm),
          label: const Text('إضافة منبه ذكر صوتي جديد'),
        ),
        const SizedBox(height: 12),
        if (alarms.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('لا توجد منبهات أذكار مضافة بعد.')),
          )
        else
          ...alarms.map((alarm) {
            final track = widget.controller.trackById(alarm.audioId);
            final isPlaying = widget.controller.playingTrackId == track.id;

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: alarm.enabled ? scheme.primary.withValues(alpha: 0.4) : scheme.outlineVariant,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            alarm.titleAr,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Switch(
                          value: alarm.enabled,
                          onChanged: (v) => widget.controller
                              .upsertDhikrAudioAlarm(alarm.copyWith(enabled: v)),
                        ),
                      ],
                    ),
                    Text(
                      alarm.dhikrText,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Chip(
                          avatar: const Icon(Icons.schedule, size: 15),
                          label: Text(alarm.scheduleSummary,
                              style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                        ),
                        Chip(
                          avatar: const Icon(Icons.audiotrack, size: 15),
                          label: Text(track.titleAr,
                              style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            if (isPlaying) {
                              widget.controller.stopAudio();
                            } else {
                              widget.controller.playTrack(track, volume: alarm.volume);
                            }
                          },
                          icon: Icon(isPlaying ? Icons.stop : Icons.play_arrow, size: 18),
                          label: Text(isPlaying ? 'إيقاف' : 'تجربة الصوت'),
                        ),
                        TextButton.icon(
                          onPressed: () => _openDhikrAlarmDialog(context, existing: alarm),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('تعديل'),
                        ),
                        IconButton(
                          onPressed: () =>
                              widget.controller.deleteDhikrAudioAlarm(alarm.id),
                          icon: const Icon(Icons.delete_outline, size: 20),
                          tooltip: 'حذف',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // ===========================================================================
  // SECTION B: Separate Prayer-Time Audio Adhkar (Independent from Adhan entry)
  // ===========================================================================
  Widget _buildPrayerTimeAdhkarSection(BuildContext context) {
    final reminders = widget.controller.settings.prayerTimeReminders;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          color: scheme.primaryContainer.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.record_voice_over_outlined, color: scheme.primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'هذا القسم منفصل تماماً عن صوت دخول الأذان — خصّص هنا أذكار وأدعية وقت الصلاة الصوتية (مثل دعاء ما بعد الأذان أو أذكار ما بعد الصلاة) وتوقيتها بدقة.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: () => _openPrayerReminderDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('إضافة ذكر صوتي لوقت الصلاة'),
        ),
        const SizedBox(height: 12),
        if (reminders.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('لا توجد أذكار صوتية لوقت الصلاة مضافة بعد.')),
          )
        else
          ...reminders.map((rem) {
            final track = widget.controller.trackById(rem.audioId);
            final isPlaying = widget.controller.playingTrackId == track.id;

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: rem.enabled ? scheme.primary.withValues(alpha: 0.45) : scheme.outlineVariant,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            rem.titleAr,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Switch(
                          value: rem.enabled,
                          onChanged: (v) => widget.controller
                              .upsertPrayerTimeReminder(rem.copyWith(enabled: v)),
                        ),
                      ],
                    ),
                    Text(
                      rem.dhikrText,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Chip(
                          avatar: const Icon(Icons.timer_outlined, size: 15),
                          label: Text(rem.scheduleSummary,
                              style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                        ),
                        Chip(
                          avatar: const Icon(Icons.audiotrack, size: 15),
                          label: Text(track.titleAr,
                              style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            if (isPlaying) {
                              widget.controller.stopAudio();
                            } else {
                              widget.controller.playTrack(track, volume: rem.volume);
                            }
                          },
                          icon: Icon(isPlaying ? Icons.stop : Icons.play_arrow, size: 18),
                          label: Text(isPlaying ? 'إيقاف' : 'تجربة الصوت'),
                        ),
                        TextButton.icon(
                          onPressed: () =>
                              _openPrayerReminderDialog(context, existing: rem),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('تعديل'),
                        ),
                        IconButton(
                          onPressed: () =>
                              widget.controller.deletePrayerTimeReminder(rem.id),
                          icon: const Icon(Icons.delete_outline, size: 20),
                          tooltip: 'حذف',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // ===========================================================================
  // DIALOG 1: Add / Edit Repeating Dhikr Audio Alarm
  // ===========================================================================
  void _openDhikrAlarmDialog(
    BuildContext context, {
    DhikrAudioAlarm? existing,
  }) {
    final titleCtrl = TextEditingController(
      text: existing?.titleAr ?? 'تذكير ذكر صوتي',
    );
    final textCtrl = TextEditingController(
      text: existing?.dhikrText ?? 'سبحان الله وبحمده، سبحان الله العظيم',
    );
    final tracks = widget.controller.allAudioTracks
        .where((t) => t.category != AudioCategory.adhan)
        .toList();
    var selectedAudioId = existing?.audioId ?? tracks.first.id;
    if (!tracks.any((t) => t.id == selectedAudioId)) {
      selectedAudioId = tracks.first.id;
    }
    var scheduleType = existing?.scheduleType ?? DhikrScheduleType.interval;
    var intervalMin = existing?.intervalMinutes ?? 30;
    var startHour = existing?.activeStartHour ?? 8;
    var endHour = existing?.activeEndHour ?? 23;
    var fixedHour = existing?.fixedHour ?? 7;
    var fixedMinute = existing?.fixedMinute ?? 0;
    final selectedDays = Set<int>.from(existing?.weekdays ?? const <int>[]);

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: Text(existing == null
                    ? 'إضافة منبه ذكر صوتي'
                    : 'تعديل منبه الذكر'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'اسم المنبه',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: textCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'نص الذكر أو الدعاء',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedAudioId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'الصوت من المكتبة',
                          border: OutlineInputBorder(),
                        ),
                        items: tracks
                            .map((t) => DropdownMenuItem(
                                  value: t.id,
                                  child: Text(
                                    t.titleAr,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => selectedAudioId = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<DhikrScheduleType>(
                        initialValue: scheduleType,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'نوع التوقيت',
                          border: OutlineInputBorder(),
                        ),
                        items: DhikrScheduleType.values
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s.arabicLabel),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => scheduleType = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      if (scheduleType == DhikrScheduleType.interval) ...[
                        Text('التكرار كل: $intervalMin دقيقة'),
                        Slider(
                          value: intervalMin.toDouble(),
                          min: 10,
                          max: 180,
                          divisions: 17,
                          onChanged: (v) =>
                              setModalState(() => intervalMin = v.round()),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: startHour,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'من الساعة',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                items: List.generate(
                                  24,
                                  (h) => DropdownMenuItem(
                                    value: h,
                                    child: Text('$h:00'),
                                  ),
                                ),
                                onChanged: (v) {
                                  if (v != null) setModalState(() => startHour = v);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: endHour,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'إلى الساعة',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                items: List.generate(
                                  24,
                                  (h) => DropdownMenuItem(
                                    value: h,
                                    child: Text('$h:00'),
                                  ),
                                ),
                                onChanged: (v) {
                                  if (v != null) setModalState(() => endHour = v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: fixedHour,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'الساعة (0-23)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                items: List.generate(
                                  24,
                                  (h) => DropdownMenuItem(
                                    value: h,
                                    child: Text(h.toString().padLeft(2, '0')),
                                  ),
                                ),
                                onChanged: (v) {
                                  if (v != null) setModalState(() => fixedHour = v);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: fixedMinute,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'الدقيقة',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                items: const [0, 5, 10, 15, 20, 30, 40, 45, 50]
                                    .map((m) => DropdownMenuItem(
                                          value: m,
                                          child: Text(m.toString().padLeft(2, '0')),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setModalState(() => fixedMinute = v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      const Text(
                        'أيام التفعيل (اتركها فارغة للتكرار يومياً):',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: const [
                          (DateTime.saturday, 'سبت'),
                          (DateTime.sunday, 'أحد'),
                          (DateTime.monday, 'إثنين'),
                          (DateTime.tuesday, 'ثلاثاء'),
                          (DateTime.wednesday, 'أربعاء'),
                          (DateTime.thursday, 'خميس'),
                          (DateTime.friday, 'جمعة'),
                        ].map((pair) {
                          final selected = selectedDays.contains(pair.$1);
                          return FilterChip(
                            label: Text(pair.$2, style: const TextStyle(fontSize: 12)),
                            selected: selected,
                            visualDensity: VisualDensity.compact,
                            onSelected: (v) {
                              setModalState(() {
                                if (v) {
                                  selectedDays.add(pair.$1);
                                } else {
                                  selectedDays.remove(pair.$1);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    child: const Text('إلغاء'),
                  ),
                  FilledButton(
                    onPressed: () {
                      final alarm = DhikrAudioAlarm(
                        id: existing?.id ??
                            'da_${DateTime.now().millisecondsSinceEpoch}',
                        titleAr: titleCtrl.text.trim().isEmpty
                            ? 'منبه ذكر'
                            : titleCtrl.text.trim(),
                        dhikrText: textCtrl.text.trim().isEmpty
                            ? 'سبحان الله وبحمده'
                            : textCtrl.text.trim(),
                        audioId: selectedAudioId,
                        scheduleType: scheduleType,
                        intervalMinutes: intervalMin,
                        activeStartHour: startHour,
                        activeEndHour: endHour,
                        fixedHour: fixedHour,
                        fixedMinute: fixedMinute,
                        weekdays: selectedDays.toList()..sort(),
                        enabled: existing?.enabled ?? true,
                      );
                      widget.controller.upsertDhikrAudioAlarm(alarm);
                      Navigator.of(dialogCtx).pop();
                    },
                    child: const Text('حفظ المنبه'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ===========================================================================
  // DIALOG 2: Add / Edit Prayer-Time Audio Adhkar Reminder
  // ===========================================================================
  void _openPrayerReminderDialog(
    BuildContext context, {
    PrayerTimeAudioReminder? existing,
  }) {
    final titleCtrl = TextEditingController(
      text: existing?.titleAr ?? 'ذكر وقت الصلاة',
    );
    final textCtrl = TextEditingController(
      text: existing?.dhikrText ??
          'اللهم رب هذه الدعوة التامة والصلاة القائمة...',
    );
    final tracks = widget.controller.allAudioTracks
        .where((t) => t.category != AudioCategory.adhan)
        .toList();
    var selectedAudioId = existing?.audioId ?? tracks.first.id;
    if (!tracks.any((t) => t.id == selectedAudioId)) {
      selectedAudioId = tracks.first.id;
    }
    var relation = existing?.relation ?? PrayerOffsetRelation.afterAdhan;
    var offsetMinutes = existing?.offsetMinutes ?? 5;
    final selectedPrayers = Set<PrayerId>.from(
      existing?.prayers ??
          const [
            PrayerId.fajr,
            PrayerId.dhuhr,
            PrayerId.asr,
            PrayerId.maghrib,
            PrayerId.isha,
          ],
    );

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: Text(existing == null
                    ? 'إضافة ذكر صوتي لوقت الصلاة'
                    : 'تعديل ذكر وقت الصلاة'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'عنوان التذكير',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: textCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'نص الذكر أو الدعاء',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedAudioId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'الصوت الخاص بالتذكير',
                          border: OutlineInputBorder(),
                        ),
                        items: tracks
                            .map((t) => DropdownMenuItem(
                                  value: t.id,
                                  child: Text(
                                    t.titleAr,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => selectedAudioId = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<PrayerOffsetRelation>(
                        initialValue: relation,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'التوقيت بالنسبة للأذان',
                          border: OutlineInputBorder(),
                        ),
                        items: PrayerOffsetRelation.values
                            .map((r) => DropdownMenuItem(
                                  value: r,
                                  child: Text(r.arabicLabel),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => relation = v);
                        },
                      ),
                      const SizedBox(height: 8),
                      Text('${relation.arabicLabel} بـ $offsetMinutes دقيقة'),
                      Slider(
                        value: offsetMinutes.toDouble(),
                        min: 1,
                        max: 45,
                        divisions: 44,
                        onChanged: (v) =>
                            setModalState(() => offsetMinutes = v.round()),
                      ),
                      const Text('الصلوات المشمولة:', style: TextStyle(fontSize: 12)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: const [
                          PrayerId.fajr,
                          PrayerId.dhuhr,
                          PrayerId.asr,
                          PrayerId.maghrib,
                          PrayerId.isha,
                        ].map((p) {
                          final active = selectedPrayers.contains(p);
                          return FilterChip(
                            label: Text(p.arabicName),
                            selected: active,
                            visualDensity: VisualDensity.compact,
                            onSelected: (v) {
                              setModalState(() {
                                if (v) {
                                  selectedPrayers.add(p);
                                } else if (selectedPrayers.length > 1) {
                                  selectedPrayers.remove(p);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    child: const Text('إلغاء'),
                  ),
                  FilledButton(
                    onPressed: () {
                      final rem = PrayerTimeAudioReminder(
                        id: existing?.id ??
                            'ptr_${DateTime.now().millisecondsSinceEpoch}',
                        titleAr: titleCtrl.text.trim().isEmpty
                            ? 'ذكر وقت الصلاة'
                            : titleCtrl.text.trim(),
                        dhikrText: textCtrl.text.trim(),
                        audioId: selectedAudioId,
                        relation: relation,
                        offsetMinutes: offsetMinutes,
                        prayers: selectedPrayers.toList(),
                        enabled: existing?.enabled ?? true,
                      );
                      widget.controller.upsertPrayerTimeReminder(rem);
                      Navigator.of(dialogCtx).pop();
                    },
                    child: const Text('حفظ التذكير'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

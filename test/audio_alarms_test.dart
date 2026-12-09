import 'package:flutter_test/flutter_test.dart';
import 'package:sakina_adhan/models/alarm_models.dart';
import 'package:sakina_adhan/models/audio_track.dart';
import 'package:sakina_adhan/state/sakina_controller.dart';

void main() {
  group('3 Independent Audio Alarm Engines', () {
    test('DhikrAudioAlarm fires on interval only within active hours', () {
      const alarm = DhikrAudioAlarm(
        id: 'test_int',
        titleAr: 'الصلاة على النبي',
        dhikrText: 'اللهم صل وسلم على نبينا محمد',
        audioId: 'dhikr_salawat',
        scheduleType: DhikrScheduleType.interval,
        intervalMinutes: 30,
        activeStartHour: 8,
        activeEndHour: 22,
        fixedHour: 8,
        fixedMinute: 0,
        weekdays: [],
        enabled: true,
      );

      // Inside active hours on aligned 30-min mark -> fires
      expect(alarm.matchesTime(DateTime(2026, 5, 1, 10, 30, 0), null), isTrue);

      // Outside active hours (03:00 AM sleeping) -> does not fire
      expect(alarm.matchesTime(DateTime(2026, 5, 1, 3, 0, 0), null), isFalse);

      // Only 15 mins after last fire -> does not fire yet
      final last = DateTime(2026, 5, 1, 10, 30, 0);
      expect(alarm.matchesTime(DateTime(2026, 5, 1, 10, 45, 0), last), isFalse);

      // 30 mins after last fire -> fires again
      expect(alarm.matchesTime(DateTime(2026, 5, 1, 11, 0, 0), last), isTrue);
    });

    test('DhikrAudioAlarm respects fixed time and weekday filters (Friday only)', () {
      const fridayAlarm = DhikrAudioAlarm(
        id: 'test_fri',
        titleAr: 'سورة الكهف',
        dhikrText: 'قراءة سورة الكهف',
        audioId: 'dhikr_salawat',
        scheduleType: DhikrScheduleType.fixedTime,
        intervalMinutes: 60,
        activeStartHour: 8,
        activeEndHour: 22,
        fixedHour: 13,
        fixedMinute: 0,
        weekdays: [DateTime.friday],
        enabled: true,
      );

      // 2026-05-01 is Friday
      final friday1pm = DateTime(2026, 5, 1, 13, 0, 0);
      expect(friday1pm.weekday, DateTime.friday);
      expect(fridayAlarm.matchesTime(friday1pm, null), isTrue);

      // Already fired in the same minute -> does not double-fire
      expect(fridayAlarm.matchesTime(friday1pm, friday1pm), isFalse);

      // Saturday 1pm -> does not fire
      final sat1pm = DateTime(2026, 5, 2, 13, 0, 0);
      expect(fridayAlarm.matchesTime(sat1pm, null), isFalse);
    });

    test('Adhan entry alarm and Prayer-Time Audio Adhkar fire independently', () {
      final controller = SakinaController(
        nowProvider: () => DateTime(2026, 5, 1, 12, 0, 0),
        enableTimers: false,
      );

      final dhuhrTime = controller.todaySchedule.dhuhr;

      // 1) Exact Adhan entry fires Engine 1
      controller.evaluateAlarmsAt(dhuhrTime);
      expect(controller.activeBanner, isNotNull);
      expect(controller.activeBanner!.title, contains('دخول وقت صلاة الظهر'));

      controller.dismissAlertBanner();

      // 2) 3 minutes after Adhan fires Engine 2 (دعاء ما بعد الأذان) independently
      controller.evaluateAlarmsAt(dhuhrTime.add(const Duration(minutes: 3)));
      expect(controller.activeBanner, isNotNull);
      expect(controller.activeBanner!.title, contains('دعاء ما بعد الأذان'));

      controller.dispose();
    });

    test('Audio Library supports adding and removing custom user audio tracks', () async {
      final controller = SakinaController(enableTimers: false);
      final initialCount = controller.tracksForCategory(AudioCategory.adhan).length;

      await controller.addCustomAudioPath(
        titleAr: 'أذان مخصص من جهازي',
        localPath: '/tmp/my_adhan.mp3',
        category: AudioCategory.adhan,
      );

      final afterAdd = controller.tracksForCategory(AudioCategory.adhan);
      expect(afterAdd.length, initialCount + 1);
      final added = afterAdd.last;
      expect(added.isUserCustom, isTrue);

      await controller.deleteCustomAudioTrack(added.id);
      expect(controller.tracksForCategory(AudioCategory.adhan).length, initialCount);

      controller.dispose();
    });
  });
}

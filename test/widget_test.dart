import 'package:flutter_test/flutter_test.dart';
import 'package:sakina_adhan/main.dart';
import 'package:sakina_adhan/state/sakina_controller.dart';
import 'package:sakina_adhan/ui/widgets/floating_clock_widget.dart';

void main() {
  testWidgets(
      'SakinaAdhanApp renders RTL prayers, audio alarms, audio library, floating clock, and updates',
      (WidgetTester tester) async {
    final controller = SakinaController(
      nowProvider: () => DateTime(2026, 4, 10, 14, 0),
      enableTimers: false,
    );

    await tester.pumpWidget(SakinaAdhanApp(controller: controller));
    await tester.pumpAndSettle();

    // App title & next prayer hero visible
    expect(find.text('سكينة'), findsOneWidget);
    expect(find.text('الصلاة القادمة'), findsWidgets);
    expect(find.byType(FloatingClockWidget), findsOneWidget);

    // Navigate to Audio Alarms tab (repeating dhikr & prayer-time adhkar)
    await tester.tap(find.text('المنبهات'));
    await tester.pumpAndSettle();
    expect(find.text('منبهات الأذكار المتكررة'), findsOneWidget);
    expect(find.text('أذكار وقت الصلاة'), findsOneWidget);

    await tester.tap(find.text('أذكار وقت الصلاة'));
    await tester.pumpAndSettle();
    expect(find.text('دعاء ما بعد الأذان'), findsWidgets);

    // Navigate to Audio Library tab
    await tester.tap(find.text('الصوتيات'));
    await tester.pumpAndSettle();
    expect(find.text('أذان الحرم المكي'), findsOneWidget);

    // Navigate to Adhkar tab
    await tester.tap(find.text('الأذكار'));
    await tester.pumpAndSettle();
    expect(find.text('أذكار الصباح'), findsOneWidget);

    // Navigate to Settings tab and trigger simulated auto-update notification
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();

    final simButton = find.text('تجربة إشعار تحديث');
    await tester.scrollUntilVisible(simButton, 300);
    await tester.ensureVisible(simButton);
    await tester.pumpAndSettle();
    await tester.tap(simButton);
    await tester.pumpAndSettle();

    expect(find.textContaining('تحديث جديد متاح'), findsOneWidget);

    controller.dispose();
  });
}

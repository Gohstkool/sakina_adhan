import 'package:material_ui/material_ui.dart';

import '../core/app_config.dart';
import '../state/sakina_controller.dart';
import 'screens/adhkar_screen.dart';
import 'screens/audio_alarms_screen.dart';
import 'screens/audio_library_screen.dart';
import 'screens/prayers_screen.dart';
import 'screens/settings_screen.dart';
import 'widgets/floating_clock_widget.dart';
import 'widgets/update_banner.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
  });

  final SakinaController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final pages = [
      PrayersScreen(controller: widget.controller),
      AudioAlarmsScreen(controller: widget.controller),
      AudioLibraryScreen(controller: widget.controller),
      AdhkarScreen(controller: widget.controller),
      SettingsScreen(controller: widget.controller),
    ];

    final mainColumn = Column(
      children: [
        UpdateBanner(controller: widget.controller),
        Expanded(
          child: Stack(
            children: [
              pages[_selectedIndex],
              // Draggable Floating Countdown Clock Overlay
              FloatingClockWidget(controller: widget.controller),
              // Gentle Dhikr / Prayer Toast Banner
              if (widget.controller.activeBanner != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: _AlertToastCard(
                    banner: widget.controller.activeBanner!,
                    onDismiss: widget.controller.dismissAlertBanner,
                    onStopAudio: widget.controller.stopAudio,
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.nights_stay_rounded),
            SizedBox(width: 8),
            Text(AppConfig.appName),
          ],
        ),
        actions: [
          if (widget.controller.playingTrackId != null)
            IconButton(
              onPressed: widget.controller.stopAudio,
              icon: const Icon(Icons.stop_circle_outlined),
              tooltip: 'إيقاف الصوت الحالي',
            ),
          IconButton(
            onPressed: widget.controller.toggleDarkMode,
            icon: Icon(
              widget.controller.settings.darkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            tooltip: 'تبديل المظهر',
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) =>
                      setState(() => _selectedIndex = idx),
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.mosque_outlined),
                      selectedIcon: Icon(Icons.mosque),
                      label: Text('المواقيت'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.alarm_outlined),
                      selectedIcon: Icon(Icons.alarm),
                      label: Text('المنبهات'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.library_music_outlined),
                      selectedIcon: Icon(Icons.library_music),
                      label: Text('الصوتيات'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book),
                      label: Text('الأذكار'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings),
                      label: Text('الإعدادات'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: mainColumn),
              ],
            )
          : mainColumn,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (idx) =>
                  setState(() => _selectedIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.mosque_outlined),
                  selectedIcon: Icon(Icons.mosque),
                  label: 'المواقيت',
                ),
                NavigationDestination(
                  icon: Icon(Icons.alarm_outlined),
                  selectedIcon: Icon(Icons.alarm),
                  label: 'المنبهات',
                ),
                NavigationDestination(
                  icon: Icon(Icons.library_music_outlined),
                  selectedIcon: Icon(Icons.library_music),
                  label: 'الصوتيات',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book),
                  label: 'الأذكار',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'الإعدادات',
                ),
              ],
            ),
    );
  }
}

class _AlertToastCard extends StatelessWidget {
  const _AlertToastCard({
    required this.banner,
    required this.onDismiss,
    required this.onStopAudio,
  });

  final ActiveAlertBanner banner;
  final VoidCallback onDismiss;
  final VoidCallback onStopAudio;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(18),
      color: banner.isPrayerAlert
          ? scheme.primaryContainer
          : scheme.surfaceContainerHighest,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: banner.isPrayerAlert ? scheme.primary : scheme.outlineVariant,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              banner.isPrayerAlert
                  ? Icons.notifications_active
                  : Icons.auto_awesome,
              color: scheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    banner.title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    banner.message,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () {
                onStopAudio();
                onDismiss();
              },
              icon: const Icon(Icons.stop_circle_outlined, size: 20),
              tooltip: 'إيقاف الصوت',
            ),
            IconButton(
              onPressed: onDismiss,
              icon: const Icon(Icons.close, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'core/app_config.dart';
import 'state/sakina_controller.dart';
import 'ui/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = SakinaController();
  controller.initialize();
  runApp(SakinaAdhanApp(controller: controller));
}

class SakinaAdhanApp extends StatelessWidget {
  const SakinaAdhanApp({
    super.key,
    required this.controller,
  });

  final SakinaController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        const seed = Color(0xFF0F766E);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: '${AppConfig.appName} — ${AppConfig.appSubtitle}',
          themeMode:
              controller.settings.darkMode ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              brightness: Brightness.light,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              brightness: Brightness.dark,
            ),
          ),
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: AppShell(controller: controller),
        );
      },
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../data/cities_data.dart';
import '../../models/app_settings.dart';
import '../../services/update_service.dart';
import '../../state/sakina_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
  });

  final SakinaController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _ownerCtrl;
  late final TextEditingController _repoCtrl;

  @override
  void initState() {
    super.initState();
    _ownerCtrl = TextEditingController(
      text: widget.controller.settings.githubOwner,
    );
    _repoCtrl = TextEditingController(
      text: widget.controller.settings.githubRepo,
    );
  }

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _repoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final updateResult = widget.controller.updateResult;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        _sectionHeader(context, 'الموقع وحساب المواقيت'),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: settings.cityId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'المدينة',
                    border: OutlineInputBorder(),
                  ),
                  items: kPresetCities
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            c.displayName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) widget.controller.setCity(val);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<CalculationMethod>(
                  initialValue: settings.calculationMethod,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'طريقة الحساب',
                    border: OutlineInputBorder(),
                  ),
                  items: CalculationMethod.values
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(
                            m.arabicName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      widget.controller.setCalculationMethod(val);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<AsrMadhhab>(
                  initialValue: settings.asrMadhhab,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'مذهب وقت العصر',
                    border: OutlineInputBorder(),
                  ),
                  items: AsrMadhhab.values
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(
                            m.arabicName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) widget.controller.setAsrMadhhab(val);
                  },
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),
        _sectionHeader(context, 'الزر العائم (الساعة المصغّرة)'),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تفعيل الزر العائم للعد التنازلي'),
                  subtitle: const Text('ساعة مصغرة قابلة للسحب تعرض الوقت المتبقي للأذان'),
                  value: settings.floatingClockEnabled,
                  onChanged: widget.controller.setFloatingClockEnabled,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: FloatingClockStyle.values.map((style) {
                    return ChoiceChip(
                      label: Text(style.arabicLabel),
                      selected: settings.floatingClockStyle == style,
                      onSelected: (_) =>
                          widget.controller.setFloatingClockStyle(style),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('شفافية الزر العائم'),
                    Text('${(settings.floatingClockOpacity * 100).round()}%'),
                  ],
                ),
                Slider(
                  value: settings.floatingClockOpacity,
                  min: 0.35,
                  max: 1.0,
                  onChanged: widget.controller.setFloatingClockOpacity,
                ),
                if (widget.controller.isNativeAndroidOverlayAvailable) ...[
                  const Divider(),
                  FilledButton.tonalIcon(
                    onPressed: widget.controller.toggleNativeAndroidOverlay,
                    icon: Icon(
                      widget.controller.nativeOverlayActive
                          ? Icons.layers_clear
                          : Icons.layers,
                    ),
                    label: Text(
                      widget.controller.nativeOverlayActive
                          ? 'إيقاف الزر العائم فوق كل تطبيقات أندرويد'
                          : 'تفعيل الزر العائم فوق كل تطبيقات أندرويد',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),
        _sectionHeader(context, 'التنبيهات والمظهر'),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('تنبيه قبل الأذان'),
                    Text(
                      settings.preAdhanMinutes == 0
                          ? 'متوقف'
                          : 'قبل ${settings.preAdhanMinutes} دقيقة',
                    ),
                  ],
                ),
                Slider(
                  value: settings.preAdhanMinutes.toDouble(),
                  min: 0,
                  max: 30,
                  divisions: 6,
                  onChanged: (v) =>
                      widget.controller.setPreAdhanMinutes(v.round()),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تذكير دوري خفيف بالأذكار'),
                  subtitle: Text(
                    'كل ${settings.periodicDhikrIntervalMinutes} دقيقة بدون إزعاج',
                  ),
                  value: settings.periodicDhikrEnabled,
                  onChanged: widget.controller.setPeriodicDhikrEnabled,
                ),
                if (settings.periodicDhikrEnabled)
                  Slider(
                    value: settings.periodicDhikrIntervalMinutes.toDouble(),
                    min: 15,
                    max: 120,
                    divisions: 7,
                    onChanged: (v) =>
                        widget.controller.setPeriodicDhikrInterval(v.round()),
                  ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('الوضع الليلي'),
                  value: settings.darkMode,
                  onChanged: (_) => widget.controller.toggleDarkMode(),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),
        _sectionHeader(context, 'نظام التحديث الآلي (GitHub Releases)'),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'الإصدار الحالي',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Chip(label: Text('v${AppConfig.currentVersion}')),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('فحص تلقائي للتحديثات'),
                  subtitle: const Text(
                    'يفحص GitHub Releases تلقائياً ويخطر الجهاز فور نشر إصدار جديد',
                  ),
                  value: settings.autoCheckUpdates,
                  onChanged: widget.controller.setAutoCheckUpdates,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ownerCtrl,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'GitHub Owner',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _repoCtrl,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'Repository',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: updateResult.status ==
                              UpdateCheckStatus.checking
                          ? null
                          : () async {
                              await widget.controller.setGithubRepository(
                                owner: _ownerCtrl.text,
                                repo: _repoCtrl.text,
                              );
                              await widget.controller.checkForUpdates();
                            },
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(
                        updateResult.status == UpdateCheckStatus.checking
                            ? 'جارٍ الفحص...'
                            : 'حفظ وفحص التحديثات',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: widget.controller.simulateUpdateNotification,
                      icon: const Icon(Icons.notifications_active_outlined, size: 18),
                      label: const Text('تجربة إشعار تحديث'),
                    ),
                  ],
                ),
                if (updateResult.status != UpdateCheckStatus.idle) ...[
                  const SizedBox(height: 10),
                  Text(
                    _statusDescription(updateResult),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 4),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  String _statusDescription(UpdateCheckResult result) {
    switch (result.status) {
      case UpdateCheckStatus.idle:
        return '';
      case UpdateCheckStatus.checking:
        return 'جارٍ التحقق من أحدث إصدار على GitHub Releases...';
      case UpdateCheckStatus.upToDate:
        return result.errorMessage ?? 'التطبيق محدّث على آخر إصدار ✓';
      case UpdateCheckStatus.updateAvailable:
        return 'تم العثور على إصدار جديد: ${result.release?.tagName}';
      case UpdateCheckStatus.notConfigured:
      case UpdateCheckStatus.error:
        return result.errorMessage ?? 'تعذر التحقق من التحديثات.';
    }
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/app_config.dart';
import '../../state/sakina_controller.dart';

/// Displays an automatic notification bar when a newer GitHub Release is detected.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({
    super.key,
    required this.controller,
  });

  final SakinaController controller;

  @override
  Widget build(BuildContext context) {
    if (!controller.showUpdateBanner) return const SizedBox.shrink();
    final release = controller.updateResult.release;
    if (release == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.system_update_alt, color: scheme.onPrimaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تحديث جديد متاح (${release.tagName})',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scheme.onPrimaryContainer,
                      ),
                ),
                Text(
                  'الإصدار الحالي v${AppConfig.currentVersion} — اضغط للتفاصيل والتحميل',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () => _showReleaseDialog(context),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('التفاصيل'),
          ),
          IconButton(
            onPressed: controller.dismissUpdateBanner,
            icon: Icon(
              Icons.close,
              size: 18,
              color: scheme.onPrimaryContainer,
            ),
            tooltip: 'إخفاء',
          ),
        ],
      ),
    );
  }

  void _showReleaseDialog(BuildContext context) {
    final result = controller.updateResult;
    final release = result.release;
    if (release == null) return;
    final asset = result.platformAsset;
    final targetUrl = asset?.downloadUrl ?? release.htmlUrl;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(release.title.isNotEmpty
                ? release.title
                : 'تحديث جديد ${release.tagName}'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'الإصدار الجديد: ${release.version} (الحالي: ${AppConfig.currentVersion})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (asset != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'حزمة جهازك: ${asset.name} ${asset.formattedSize.isNotEmpty ? "(${asset.formattedSize})" : ""}',
                    ),
                  ],
                  if (release.notes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'ما الجديد في هذا التحديث:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(release.notes),
                  ],
                  const SizedBox(height: 12),
                  SelectableText(
                    targetUrl,
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('لاحقاً'),
              ),
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: targetUrl));
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم نسخ رابط تحميل التحديث — افتحه في المتصفح للتثبيت'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('نسخ رابط التحميل'),
              ),
            ],
          ),
        );
      },
    );
  }
}

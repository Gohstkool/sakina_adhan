import 'package:material_ui/material_ui.dart';

import '../../core/prayer_calculator.dart';
import '../../models/app_settings.dart';
import '../../state/sakina_controller.dart';

/// Draggable floating countdown clock widget ("الزر العائم") that stays visible
/// above the app workspace across all devices (Mobile & Desktop) and mirrors
/// the Android system-wide FloatingClockService design.
class FloatingClockWidget extends StatefulWidget {
  const FloatingClockWidget({
    super.key,
    required this.controller,
  });

  final SakinaController controller;

  @override
  State<FloatingClockWidget> createState() => _FloatingClockWidgetState();
}

class _FloatingClockWidgetState extends State<FloatingClockWidget> {
  Offset? _position;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    if (!settings.floatingClockEnabled) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final maxHeight = constraints.maxHeight;
        final defaultY = maxHeight > 140 ? maxHeight - 86 : 8.0;
        final currentPos = _position ?? Offset(16, defaultY);

        final clampedX = currentPos.dx.clamp(8.0, (maxWidth - 150).clamp(8.0, maxWidth));
        final clampedY = currentPos.dy.clamp(8.0, (maxHeight - 86).clamp(8.0, maxHeight));

        final scheme = Theme.of(context).colorScheme;
        final urgent = widget.controller.isUrgentCountdown;
        final borderColor = urgent ? Colors.amber.shade700 : scheme.primary;
        final next = widget.controller.nextPrayer;

        return Stack(
          children: [
            Positioned(
              left: clampedX,
              top: clampedY,
              child: Opacity(
                opacity: settings.floatingClockOpacity.clamp(0.35, 1.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onPanUpdate: (details) {
                        setState(() {
                          _position = Offset(
                            (clampedX + details.delta.dx)
                                .clamp(8.0, (maxWidth - 140).clamp(8.0, maxWidth)),
                            (clampedY + details.delta.dy)
                                .clamp(8.0, (maxHeight - 86).clamp(8.0, maxHeight)),
                          );
                        });
                      },
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Material(
                        elevation: 6,
                        color: scheme.surfaceContainerHigh,
                        shape: settings.floatingClockStyle ==
                                FloatingClockStyle.circle
                            ? CircleBorder(
                                side: BorderSide(color: borderColor, width: 2),
                              )
                            : StadiumBorder(
                                side: BorderSide(color: borderColor, width: 2),
                              ),
                        child: _buildClockFace(
                          context: context,
                          style: settings.floatingClockStyle,
                          prayerName: next.prayer.arabicName,
                          remaining: next.remaining,
                          accent: borderColor,
                        ),
                      ),
                    ),
                    if (_expanded) ...[
                      const SizedBox(height: 8),
                      Material(
                        elevation: 8,
                        borderRadius: BorderRadius.circular(16),
                        color: scheme.surfaceContainerHighest,
                        child: Container(
                          width: 215,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'الصلاة القادمة: ${next.prayer.arabicName}',
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  InkWell(
                                    onTap: () => setState(() => _expanded = false),
                                    child: const Icon(Icons.close, size: 16),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'الموعد: ${formatArabicTime(next.time)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const Divider(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.tonal(
                                      onPressed: widget.controller.incrementQuickTasbih,
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: const Text('تسبيح +1'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${widget.controller.quickTasbihCount}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: scheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildClockFace({
    required BuildContext context,
    required FloatingClockStyle style,
    required String prayerName,
    required Duration remaining,
    required Color accent,
  }) {
    final textTheme = Theme.of(context).textTheme;

    switch (style) {
      case FloatingClockStyle.circle:
        return SizedBox(
          width: 78,
          height: 78,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                prayerName,
                style: textTheme.labelSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                formatCountdown(remaining, compact: true),
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
      case FloatingClockStyle.mini:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                formatCountdown(remaining, compact: true),
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
      case FloatingClockStyle.pill:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$prayerName بعد',
                    style: textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    formatCountdown(remaining),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.drag_indicator,
                size: 16,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        );
    }
  }
}

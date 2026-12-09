import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../models/dhikr_item.dart';
import '../../state/sakina_controller.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({
    super.key,
    required this.controller,
  });

  final SakinaController controller;

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  DhikrCategory _selectedCategory = DhikrCategory.morning;

  @override
  Widget build(BuildContext context) {
    final items = kAdhkarCatalog
        .where((d) => d.category == _selectedCategory)
        .toList();
    final completedCount =
        items.where((d) => widget.controller.remainingForDhikr(d) == 0).length;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        // Category Filter Row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: DhikrCategory.values.map((category) {
              final selected = category == _selectedCategory;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(category.arabicTitle),
                  selected: selected,
                  onSelected: (_) =>
                      setState(() => _selectedCategory = category),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 12),

        // Progress & Reset Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'المكتمل: $completedCount من ${items.length}',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              onPressed: () =>
                  widget.controller.resetAdhkarCategory(_selectedCategory),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('إعادة العداد'),
            ),
          ],
        ),

        const SizedBox(height: 6),

        // Interactive Adhkar Cards
        ...items.map((item) {
          final remaining = widget.controller.remainingForDhikr(item);
          final done = remaining == 0;

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: done ? Colors.green.shade600 : scheme.outlineVariant,
                width: done ? 1.5 : 1,
              ),
            ),
            color: done
                ? scheme.surfaceContainerLowest
                : scheme.surfaceContainerLow,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => widget.controller.decrementDhikr(item),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.text,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            height: 1.7,
                            color: done
                                ? scheme.onSurface.withValues(alpha: 0.6)
                                : scheme.onSurface,
                          ),
                    ),
                    if (item.virtue != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        item.virtue!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          done ? 'تم بحمد الله ✓' : 'اضغط على البطاقة للتسبيح',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                color: done
                                    ? Colors.green.shade700
                                    : scheme.onSurfaceVariant,
                              ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: done
                                ? Colors.green.shade600
                                : scheme.primary,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            done ? 'تم' : '$remaining / ${item.targetCount}',
                            style: TextStyle(
                              color: done
                                  ? Colors.white
                                  : scheme.onPrimary,
                              fontWeight: FontWeight.bold,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

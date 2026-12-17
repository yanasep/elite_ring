import 'dart:math';

import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/presentation/action_icon.dart';
import 'package:flutter/material.dart';

/// Previews the same clockwise positions as the ring without running actions.
class RingPreview extends StatelessWidget {
  /// Shows a layout example for an empty ring when [onEdit] is omitted.
  const RingPreview({
    super.key,
    required this.dimensions,
    required this.actions,
    this.onEdit,
    this.highlight,
    this.caption,
  });

  /// Radius, icon size and cursor thresholds of the draft.
  final Map<String, double> dimensions;

  /// Actions visible on this layer.
  final List<ActionConfig> actions;

  /// Opens a slot in the editor when supplied.
  final ValueChanged<int>? onEdit;

  /// Clockwise index of the highlighted action.
  final int? highlight;

  /// Describes the currently visible layer.
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = dimensions['radius']!;
    final size = dimensions['iconSize']!;
    final outer = dimensions['outerRadius']!;
    final extent = onEdit == null
        ? max(200.0, max(outer, radius + size / 2)) + 20
        : radius + size / 2 + 24;
    final example = actions.isEmpty && onEdit == null;
    final slots = example ? 8 : actions.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          radius: .88,
          colors: [
            colors.primaryContainer.withAlpha(130),
            colors.surfaceContainerLow,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FittedBox(
                child: SizedBox.square(
                  dimension: extent * 2,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      for (final distance
                          in onEdit == null
                              ? [outer, dimensions['innerRadius']!]
                              : [radius])
                        Container(
                          width: 2 * distance,
                          height: 2 * distance,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colors.outlineVariant,
                              width: 1.5,
                            ),
                            color: colors.primary.withAlpha(10),
                          ),
                        ),
                      Icon(
                        Icons.close,
                        size: 24,
                        color: colors.onSurfaceVariant,
                      ),
                      for (var i = 0; i < slots; i++)
                        Positioned.fromRect(
                          rect: Rect.fromCenter(
                            center:
                                Offset(extent, extent) +
                                Offset.fromDirection(
                                  2 * pi * i / slots - pi / 2,
                                  radius,
                                ),
                            width: size,
                            height: size,
                          ),
                          child: Tooltip(
                            message: example ? '' : actions[i].label,
                            child: Material(
                              color: i == (highlight ?? 0)
                                  ? colors.primary
                                  : const Color(0xff31354a),
                              shape: const CircleBorder(),
                              elevation: 3,
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: onEdit == null
                                    ? null
                                    : () => onEdit?.call(i),
                                child: example
                                    ? Icon(
                                        Icons.apps,
                                        size: size * .58,
                                        color: Colors.white,
                                      )
                                    : ActionIcon(
                                        source: actions[i].iconCodeOrPath,
                                        size: size * .58,
                                        keepColor: actions[i].isColorIcon,
                                      ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Text(
              caption ?? (example ? 'プレビュー（配置例）' : 'プレビュー（通常レイヤー）'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:io';

import 'package:elite_ring/data/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CenterIcon extends ConsumerWidget {

  const CenterIcon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    
    final executedIndex = ref.watch(executedButtonIndexProvider);
    final hoveredIndex = ref.watch(hoveredButtonIndexProvider);
    bool isHovered = hoveredIndex == null;
    
    return Transform.translate(
      offset: Offset.zero,
      child: AnimatedOpacity(
        opacity: executedIndex != null ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          width: isHovered ? 70 : 56,
          height: isHovered ? 70 : 56,
          decoration: BoxDecoration(
            color: isHovered
                ? Colors.blueAccent.withAlpha(230)
                : Colors.black.withAlpha(178),
            shape: BoxShape.circle,
            boxShadow: [
              if (isHovered)
                const BoxShadow(
                    color: Colors.blueAccent, blurRadius: 20, spreadRadius: 2),
            ],
          ),
          child: _createIconWidget(28),
        ),
      ),
    );
  }

  Widget _createIconWidget(double? size) {
    final color = Colors.white;
    return Icon(
        Icons.blur_circular,
        color: color,
        size: size,
      );
  }
}

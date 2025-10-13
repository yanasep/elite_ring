import 'dart:io';

import 'package:elite_ring/data/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CenterIcon extends ConsumerWidget {

  const CenterIcon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    
    final hoveredIndex = ref.watch(hoveredButtonIndexProvider);
    bool hovered = hoveredIndex == null;
    
    return Transform.translate(
      offset: Offset.zero,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        width: hovered ? 70 : 56,
        height: hovered ? 70 : 56,
        decoration: BoxDecoration(
          color: hovered
              ? Colors.blueAccent.withAlpha(230)
              : Colors.black.withAlpha(178),
          shape: BoxShape.circle,
          boxShadow: [
            if (hovered)
              const BoxShadow(
                  color: Colors.blueAccent, blurRadius: 20, spreadRadius: 2),
          ],
        ),
        child: _createIconWidget(28),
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

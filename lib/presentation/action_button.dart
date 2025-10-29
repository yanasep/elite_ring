import 'dart:io';

import 'package:elite_ring/data/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ActionButtonViewModel {
  final int index;
  final Offset offset;
  final String iconCodeOrPath;
  final bool isColorIcon;

  const ActionButtonViewModel({
    required this.index,
    required this.offset,
    required this.iconCodeOrPath,
    required this.isColorIcon,
  });
}

class ActionButton extends ConsumerWidget {
  final ActionButtonViewModel viewModel;

  const ActionButton({super.key, 
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    
    final executedIndex = ref.watch(executedButtonIndexProvider);
    final hoveredIndex = ref.watch(hoveredButtonIndexProvider);
    final isHovered = hoveredIndex == viewModel.index;
    final isSelfExecuted = executedIndex == viewModel.index;
    final isOtherExecuted = executedIndex != null && !isSelfExecuted;

    final size = isHovered || isSelfExecuted ? 70.0 : 56.0;
    final iconSize = isHovered || isSelfExecuted ? 32.0 : 28.0;
    final color = isHovered || isSelfExecuted
        ? Colors.blueAccent.withAlpha(230)
        : Colors.black.withAlpha(178);
    
    return Transform.translate(
      offset: viewModel.offset,
      child: AnimatedScale(
        scale: isSelfExecuted ? 1.5 : 1.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: isSelfExecuted || isOtherExecuted ? 0.0 : 1.0,
          duration: isSelfExecuted ? const Duration(milliseconds: 250) : const Duration(milliseconds: 150),
          curve: isSelfExecuted ? Curves.easeIn : Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                if (isHovered || isSelfExecuted)
                  const BoxShadow(
                      color: Colors.blueAccent,
                      blurRadius: 20,
                      spreadRadius: 2),
              ],
            ),
            child: _createIconWidget(viewModel.iconCodeOrPath, iconSize, viewModel.isColorIcon),
          ),
        ),
      ),
    );
  }

  Widget _createIconWidget(String iconCodeOrPath, double? size, bool isColor) {

    final color = Colors.white;
    
    int? codePoint = int.tryParse(iconCodeOrPath);
    if (codePoint != null) {
      return Icon(
        IconData(codePoint, fontFamily: 'MaterialIcons'),
        color: color,
        size: size,
      );
    }

    if (iconCodeOrPath.isNotEmpty) {
      final file = File(iconCodeOrPath);
      if (file.existsSync()) {
        if (isColor) {
          return Padding(
            padding: const EdgeInsets.all(10),
            child: Image.file(
              file,
              fit: BoxFit.contain,
              width: size,
              height: size,
            ),
          );
        }
        else {
          return Padding(
            padding: const EdgeInsets.all(10),
            child: ImageIcon(
              FileImage(file),
              color: color,
              size: size,
            ),
          );
        }
      }
    }
    
    return Icon(
      Icons.error, 
      color: color,
      size: size
    );
  }
}

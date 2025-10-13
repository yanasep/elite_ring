import 'dart:io';

import 'package:elite_ring/data/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ActionButtonViewModel {
  final int index;
  final Offset offset;
  final String iconCodeOrPath;
  // final ActionCommand command;

  const ActionButtonViewModel({
    required this.index,
    required this.offset,
    required this.iconCodeOrPath,
    // required this.command
  });

  void executeCommand() {
    print("execute command $index");
  }
}

class ActionButton extends ConsumerWidget {
  final ActionButtonViewModel viewModel;

  const ActionButton({super.key, 
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    
    final hoveredIndex = ref.watch(hoveredButtonIndexProvider);
    bool hovered = hoveredIndex == viewModel.index;
    
    return Transform.translate(
      offset: viewModel.offset,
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
        child: _createIconWidget(viewModel.iconCodeOrPath, hovered ? 32 : 28),
      ),
    );
  }

  Widget _createIconWidget(String iconCodeOrPath, double? size) {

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
        return ImageIcon(
          FileImage(file),
          color: color,
          size: size,
        );
      }
    }
    
    return Icon(
      Icons.error, 
      color: color,
      size: size
    );
  }
}

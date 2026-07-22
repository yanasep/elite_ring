import 'dart:io';

import 'package:elite_ring/data/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ActionButtonViewModel {
  final int index;
  final Offset offset;
  final String iconCodeOrPath;
  final bool isColorIcon;
  final double size;

  const ActionButtonViewModel({
    required this.index,
    required this.offset,
    required this.iconCodeOrPath,
    required this.isColorIcon,
    required this.size,
  });
}

class ActionButton extends ConsumerStatefulWidget {
  final ActionButtonViewModel viewModel;

  const ActionButton({super.key, required this.viewModel});

  @override
  ConsumerState<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends ConsumerState<ActionButton> {
  Future<bool>? _fileExistsFuture;
  String? _fileIconPath;

  @override
  void initState() {
    super.initState();
    _updateFileIconFuture();
  }

  @override
  void didUpdateWidget(covariant ActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel.iconCodeOrPath != widget.viewModel.iconCodeOrPath) {
      _updateFileIconFuture();
    }
  }

  void _updateFileIconFuture() {
    final iconCodeOrPath = widget.viewModel.iconCodeOrPath;
    final isMaterialIcon = int.tryParse(iconCodeOrPath) != null;
    if (iconCodeOrPath.isEmpty || isMaterialIcon) {
      _fileIconPath = null;
      _fileExistsFuture = null;
      return;
    }

    _fileIconPath = iconCodeOrPath;
    _fileExistsFuture = File(iconCodeOrPath).exists();
  }

  @override
  Widget build(BuildContext context) {
    final executedIndex = ref.watch(executedButtonIndexProvider);
    final hoveredIndex = ref.watch(hoveredButtonIndexProvider);
    final isHovered = hoveredIndex == widget.viewModel.index;
    final isSelfExecuted = executedIndex == widget.viewModel.index;
    final isOtherExecuted = executedIndex != null && !isSelfExecuted;

    final baseSize = widget.viewModel.size;
    final size = isHovered || isSelfExecuted ? baseSize * 1.25 : baseSize;
    final color = isHovered || isSelfExecuted
        ? Colors.blueAccent.withAlpha(230)
        : Colors.black.withAlpha(200);

    return Transform.translate(
      offset: widget.viewModel.offset,
      child: AnimatedScale(
        scale: isSelfExecuted ? 1.5 : 1.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: isSelfExecuted || isOtherExecuted ? 0.0 : 1.0,
          duration: isSelfExecuted
              ? const Duration(milliseconds: 250)
              : const Duration(milliseconds: 150),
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
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: _createIconWidget(
              widget.viewModel.iconCodeOrPath,
              size,
              widget.viewModel.isColorIcon,
            ),
          ),
        ),
      ),
    );
  }

  Widget _createIconWidget(String iconCodeOrPath, double size, bool isColor) {
    final color = Colors.white;

    int? codePoint = int.tryParse(iconCodeOrPath);
    if (codePoint != null) {
      const double padding = 24;
      return TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: padding, end: size - padding),
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        builder: (context, animatedSize, _) {
          return Icon(
            // ignore: non_const_argument_for_const_parameter
            IconData(codePoint, fontFamily: 'MaterialIcons'),
            color: color,
            size: animatedSize,
          );
        },
      );
    }

    if (_fileExistsFuture != null && _fileIconPath == iconCodeOrPath) {
      return FutureBuilder<bool>(
        future: _fileExistsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox.shrink();
          }

          if (snapshot.data != true) {
            return Icon(Icons.error, color: color, size: size);
          }

          final file = File(iconCodeOrPath);
          if (isColor) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Image.file(file, fit: BoxFit.contain),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(10),
            child: ImageIcon(FileImage(file), color: color),
          );
        },
      );
    }

    return Icon(Icons.error, color: color, size: size);
  }
}

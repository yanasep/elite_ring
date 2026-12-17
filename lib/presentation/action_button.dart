import 'package:elite_ring/data/providers.dart';
import 'package:elite_ring/presentation/action_icon.dart';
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

class ActionButton extends ConsumerWidget {
  final ActionButtonViewModel viewModel;

  const ActionButton({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final executedIndex = ref.watch(executedButtonIndexProvider);
    final hoveredIndex = ref.watch(hoveredButtonIndexProvider);
    final isHovered = hoveredIndex == viewModel.index;
    final isSelfExecuted = executedIndex == viewModel.index;
    final isOtherExecuted = executedIndex != null && !isSelfExecuted;

    final baseSize = viewModel.size;
    final size = isHovered || isSelfExecuted ? baseSize * 1.25 : baseSize;
    final color = isHovered || isSelfExecuted
        ? Colors.blueAccent.withAlpha(230)
        : Colors.black.withAlpha(200);

    return Transform.translate(
      offset: viewModel.offset,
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
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: size),
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              builder: (context, diameter, _) => ActionIcon(
                source: viewModel.iconCodeOrPath,
                size: diameter < 48 ? diameter * .55 : diameter - 24,
                keepColor: viewModel.isColorIcon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:elite_ring/data/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

final windowDisplayControllerProvider = Provider<WindowDisplayController>((
  ref,
) {
  return const WindowDisplayController();
});

final class WindowDisplayController {
  const WindowDisplayController();

  Future<void> applyStateChange({
    required WidgetRef ref,
    required WindowDisplayState? previous,
    required WindowDisplayState next,
  }) async {
    switch (next) {
      case WindowDisplayState.hidden:
        await _hide(ref, previous);
        break;
      case WindowDisplayState.ring:
        await _showRing();
        break;
      case WindowDisplayState.grid:
        await _showGrid(ref, previous);
        break;
    }
  }

  Future<void> _hide(WidgetRef ref, WindowDisplayState? previous) async {
    await windowManager.setIgnoreMouseEvents(true);
    ref.read(canStartGridAnimationProvider.notifier).updateValue(false);

    // If coming from the grid, hide immediately for responsiveness.
    // Otherwise, delay to prevent flicker when closing the ring.
    if (previous == WindowDisplayState.grid) {
      unawaited(windowManager.hide());
      return;
    }

    unawaited(
      Future.delayed(const Duration(milliseconds: 100), () {
        if (ref.read(windowDisplayStateProvider) == WindowDisplayState.hidden) {
          unawaited(windowManager.hide());
        }
      }),
    );
  }

  Future<void> _showRing() async {
    const ringSize = Size(500, 500);
    final cursorPoint = await screenRetriever.getCursorScreenPoint();
    final position = Offset(
      cursorPoint.dx - ringSize.width / 2,
      cursorPoint.dy - ringSize.height / 2,
    );

    await _unmaximizeIfNeeded();
    await windowManager.setSize(ringSize);
    await windowManager.setPosition(position);
    await windowManager.show();
    await windowManager.setIgnoreMouseEvents(false);
    await windowManager.focus();
  }

  Future<void> _showGrid(WidgetRef ref, WindowDisplayState? previous) async {
    ref.read(canStartGridAnimationProvider.notifier).updateValue(false);
    if (previous == WindowDisplayState.ring) {
      await windowManager.setIgnoreMouseEvents(true);
      await windowManager.hide();
    }

    final targetDisplay = await _displayContainingCursor();

    await _unmaximizeIfNeeded();
    await windowManager.setPosition(
      targetDisplay.visiblePosition ?? Offset.zero,
    );
    await windowManager.setSize(
      targetDisplay.visibleSize ?? const Size(1280, 720),
    );
    await windowManager.show();
    await windowManager.setIgnoreMouseEvents(false);
    await windowManager.focus();
    ref.read(canStartGridAnimationProvider.notifier).updateValue(true);
  }

  Future<Display> _displayContainingCursor() async {
    final cursorPoint = await screenRetriever.getCursorScreenPoint();
    final allDisplays = await screenRetriever.getAllDisplays();

    for (final display in allDisplays) {
      final displayRect = Rect.fromLTWH(
        display.visiblePosition?.dx ?? 0,
        display.visiblePosition?.dy ?? 0,
        display.visibleSize?.width ?? 0,
        display.visibleSize?.height ?? 0,
      );
      if (displayRect.contains(cursorPoint)) {
        return display;
      }
    }

    return screenRetriever.getPrimaryDisplay();
  }

  Future<void> _unmaximizeIfNeeded() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    }
  }
}

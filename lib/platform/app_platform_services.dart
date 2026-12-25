import 'package:elite_ring/l10n/strings.dart';
import 'package:elite_ring/data/command_executor.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/platform/window_candidate.dart';
import 'package:flutter/widgets.dart';

typedef WindowSelectionHandler = void Function(List<WindowCandidate> windows);

/// Platform-specific services used by the shared Flutter UI.
abstract interface class AppPlatformServices {
  Future<void> initialize();

  /// Opens an existing file using its system association.
  Future<void> openFile(String path);

  /// Replaces the current binding, or suspends it for an empty list.
  void registerActivationHotKey({
    required List<int> keys,
    required VoidCallback onDown,
    required VoidCallback onUp,
  });

  Future<void> initializeTray({
    required AppLocalizations Function() strings,
    required VoidCallback onSettings,
    required VoidCallback onRefresh,
    required VoidCallback onExit,
  });

  Future<Object> getWindowSelectorDestinationId();

  int getSecondaryActionButtonState();

  ModifierKey? getActiveModifierKey(List<ModifierKey> modifierKeys);

  Future<bool> isOverlayWindowVisible();

  Future<Offset> getCursorPositionInOverlayWindow();

  CommandExecutor createCommandExecutor({
    required AppLocalizations Function() strings,
    required bool moveToCursorMonitor,
    required WindowSelectionHandler selectWindows,
  });

  Widget buildWindowSelector({
    required List<WindowCandidate> windows,
    required Object destinationId,
    required ValueChanged<WindowCandidate> onSelect,
    required VoidCallback onBackgroundTap,
    required bool canStartAnimation,
  });

  void exitApplication();
}

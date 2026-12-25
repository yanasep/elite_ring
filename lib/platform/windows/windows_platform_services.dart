import 'dart:ffi';
import 'dart:io';

import 'package:elite_ring/l10n/strings.dart';
import 'package:elite_ring/data/command_executor.dart';
import 'package:elite_ring/data/command_executor_win.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/platform/app_platform_services.dart';
import 'package:elite_ring/platform/window_candidate.dart';
import 'package:elite_ring/platform/windows/windows_thumbnail_grid.dart';
import 'package:elite_ring/util/global_hotkey_manager.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/widgets.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:system_tray/system_tray.dart';
import 'package:win32/win32.dart';
import 'package:win_toast/win_toast.dart';
import 'package:window_manager/window_manager.dart';

final class WindowsPlatformServices implements AppPlatformServices {
  @override
  Future<void> initialize() async {
    // Re-registering hooks is useful during hot reload.
    globalHotKeyManager.unregisterAll();

    WinToast.instance().initialize(
      aumId: 'com.yanasep.EliteRing',
      displayName: 'Elite Ring',
      iconPath: 'assets/app_icon.ico',
      clsid: '',
    );
  }

  @override
  void registerActivationHotKey({
    required List<int> keys,
    required VoidCallback onDown,
    required VoidCallback onUp,
  }) {
    globalHotKeyManager.unregisterAll();
    if (keys.isEmpty) return;
    globalHotKeyManager.registerHotKey(keys, (event) {
      if (event == ComboEventType.down) {
        onDown();
      } else if (event == ComboEventType.up) {
        onUp();
      }
    });
  }

  @override
  Future<void> initializeTray({
    required AppLocalizations Function() strings,
    required VoidCallback onSettings,
    required VoidCallback onRefresh,
    required VoidCallback onExit,
  }) async {
    final systemTray = SystemTray();

    await systemTray.initSystemTray(
      title: '',
      iconPath: 'assets/app_icon.ico',
      toolTip: 'Elite Ring',
    );

    final menus = <String, Future<Menu>>{};
    Future<Menu> buildMenu(AppLocalizations labels) async {
      final menu = Menu();
      await menu.buildFrom([
        MenuItemLabel(label: labels.settings, onClicked: (_) => onSettings()),
        MenuItemLabel(label: labels.refresh, onClicked: (_) => onRefresh()),
        MenuSeparator(),
        MenuItemLabel(label: labels.exit, onClicked: (_) => onExit()),
      ]);
      return menu;
    }

    systemTray.registerSystemTrayEventHandler((eventName) async {
      if (eventName == 'right-click') {
        final labels = strings();
        final menu = await menus.putIfAbsent(
          labels.localeName,
          () => buildMenu(labels),
        );
        await systemTray.setContextMenu(menu);
        systemTray.popUpContextMenu();
      }
    });
  }

  @override
  Future<void> openFile(String path) async {
    if (!await File(path).exists()) {
      throw PathNotFoundException(path, const OSError('File not found', 2));
    }
    final file = path.toNativeUtf16();
    try {
      final result = ShellExecute(
        0,
        nullptr,
        file,
        nullptr,
        nullptr,
        SW_SHOWNORMAL,
      );
      if (result <= 32) {
        throw FileSystemException(
          'ShellExecute failed',
          path,
          OSError('', result),
        );
      }
    } finally {
      malloc.free(file);
    }
  }

  @override
  Future<Object> getWindowSelectorDestinationId() {
    return windowManager.getId();
  }

  @override
  int getSecondaryActionButtonState() {
    return GetKeyState(VK_RBUTTON);
  }

  @override
  ModifierKey? getActiveModifierKey(List<ModifierKey> modifierKeys) {
    for (final modifierKey in modifierKeys) {
      if (_isModifierPressed(modifierKey)) {
        return modifierKey;
      }
    }
    return null;
  }

  bool _isModifierPressed(ModifierKey modifierKey) {
    return switch (modifierKey) {
      ModifierKey.alt => _isVirtualKeyPressed(VK_MENU),
      ModifierKey.control => _isVirtualKeyPressed(VK_CONTROL),
      ModifierKey.shift => _isVirtualKeyPressed(VK_SHIFT),
      ModifierKey.meta =>
        _isVirtualKeyPressed(VK_LWIN) || _isVirtualKeyPressed(VK_RWIN),
    };
  }

  bool _isVirtualKeyPressed(int virtualKey) {
    return (GetAsyncKeyState(virtualKey) & 0x8000) != 0;
  }

  @override
  Future<bool> isOverlayWindowVisible() {
    return windowManager.isVisible();
  }

  @override
  Future<Offset> getCursorPositionInOverlayWindow() async {
    final results = await Future.wait([
      screenRetriever.getCursorScreenPoint(),
      windowManager.getPosition(),
    ]);

    final cursorGlobal = results[0];
    final windowPosition = results[1];
    return cursorGlobal - windowPosition;
  }

  @override
  CommandExecutor createCommandExecutor({
    required AppLocalizations Function() strings,
    required bool moveToCursorMonitor,
    required WindowSelectionHandler selectWindows,
  }) {
    return CommandExecutorWindows(
      strings: strings,
      selectWindows: selectWindows,
      moveToCursorMonitor: moveToCursorMonitor,
    );
  }

  @override
  Widget buildWindowSelector({
    required List<WindowCandidate> windows,
    required Object destinationId,
    required ValueChanged<WindowCandidate> onSelect,
    required VoidCallback onBackgroundTap,
    required bool canStartAnimation,
  }) {
    return WindowsThumbnailGrid(
      windows: windows,
      destinationHwnd: destinationId as int,
      onSelect: onSelect,
      onBackgroundTap: onBackgroundTap,
      canStartAnimation: canStartAnimation,
    );
  }

  @override
  void exitApplication() {
    exit(0);
  }
}

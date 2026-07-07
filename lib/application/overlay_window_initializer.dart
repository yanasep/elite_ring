import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

final class OverlayWindowInitializer {
  const OverlayWindowInitializer();

  Future<void> initialize() async {
    const windowSize = Size(500, 500);

    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      skipTaskbar: true,
      size: windowSize,
      backgroundColor: Colors.transparent,
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
      alwaysOnTop: true,
    );

    await windowManager.waitUntilReadyToShow(windowOptions);
    await windowManager.setHasShadow(false);
    await windowManager.setAsFrameless();
    await windowManager.setIgnoreMouseEvents(true);
    await windowManager.hide();
  }
}

import 'dart:io';

import 'package:elite_ring/data/providers.dart';
import 'package:elite_ring/data/settings_reposiroty.dart';
import 'package:elite_ring/presentation/action_ring.dart';
import 'package:elite_ring/util/global_hotkey_manager.dart';
import 'package:elite_ring/util/thumbnail_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_tray/system_tray.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:win32/win32.dart';
import 'package:win_toast/win_toast.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const windowSize = Size(500, 500);

  await windowManager.ensureInitialized();
  WindowOptions windowOptions = const WindowOptions(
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

  // for hot reload
  globalHotKeyManager.unregisterAll();

  // initialize toast with you aumId, displayName and iconPath
  WinToast.instance().initialize(
    aumId: 'com.yanasep.EliteRing',
    displayName: 'Elite Ring',
    iconPath: 'assets/app_icon.ico',
    clsid: '',
  );

  runApp(ProviderScope(child: MyApp()));

  // await Future.delayed(Duration(milliseconds: 100));
  // await windowManager.hide();

  // final hwnd = await windowManager.getId();
  // final rect = getMonitorRect(hwnd);
  // windowManager.setSize(Size(rect.width.toDouble(), rect.height.to));
  // runApp(MaterialApp(
  //   home: ThumbnailGrid(
  //       hwndList: findWindowsByExeName("code.exe"),
  //       destinationHwnd: hwnd,
  //       onSelect: (hwnd) {
  //         print('Selected window: $hwnd');
  //       },
  //     ),
  // )
  // );
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return _MyAppState();
  }
}

class _MyAppState extends ConsumerState<MyApp> {
  int? _mainAppHwnd;

  @override
  void initState() {
    super.initState();
    _initTray();
    _initHotKey();

    // Get the window handle for the thumbnail destination
    windowManager.getId().then((hwnd) {
      if (mounted) {
        setState(() {
          _mainAppHwnd = hwnd;
        });
      }
    });
  }

  void _initHotKey() {
    final hotKey = [VK_XBUTTON2];
    globalHotKeyManager.registerHotKey(hotKey, (event) {
      if (event == ComboEventType.down) {
        ref.read(isShowInputNotifierProvider.notifier).updateValue(true);
      } else if (event == ComboEventType.up) {
        ref.read(isShowInputNotifierProvider.notifier).updateValue(false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // --- Window State Machine Listener ---
    ref.listen<WindowDisplayState>(windowDisplayStateProvider, (
      previous,
      next,
    ) async {
      switch (next) {
        case WindowDisplayState.hidden:
          await windowManager.setIgnoreMouseEvents(true);
          ref.read(canStartGridAnimationProvider.notifier).updateValue(false);
          // If coming from the grid, hide immediately for responsiveness.
          // Otherwise, delay to prevent flicker when closing the ring.
          if (previous == WindowDisplayState.grid) {
            windowManager.hide();
          } else {
            Future.delayed(const Duration(milliseconds: 100), () {
              if (ref.read(windowDisplayStateProvider) ==
                  WindowDisplayState.hidden) {
                windowManager.hide();
              }
            });
          }
          break;

        case WindowDisplayState.ring:
          const ringSize = Size(500, 500);
          final cursorPoint = await screenRetriever.getCursorScreenPoint();
          final position = Offset(
            cursorPoint.dx - ringSize.width / 2,
            cursorPoint.dy - ringSize.height / 2,
          );

          if (await windowManager.isMaximized()) {
            await windowManager.unmaximize();
          }
          await windowManager.setSize(ringSize);
          await windowManager.setPosition(position);
          await windowManager.show();
          await windowManager.setIgnoreMouseEvents(false);
          await windowManager.focus();
          break;

        case WindowDisplayState.grid:
          final cursorPoint = await screenRetriever.getCursorScreenPoint();
          final allDisplays = await screenRetriever.getAllDisplays();
          Display? targetDisplay;
          for (final display in allDisplays) {
            final displayRect = Rect.fromLTWH(
              display.visiblePosition?.dx ?? 0,
              display.visiblePosition?.dy ?? 0,
              display.visibleSize?.width ?? 0,
              display.visibleSize?.height ?? 0,
            );
            if (displayRect.contains(cursorPoint)) {
              targetDisplay = display;
              break;
            }
          }
          targetDisplay ??= await screenRetriever.getPrimaryDisplay();

          if (await windowManager.isMaximized()) {
            await windowManager.unmaximize();
          }
          await windowManager.setPosition(
            targetDisplay.visiblePosition ?? Offset.zero,
          );
          await windowManager.setSize(
            targetDisplay.visibleSize ?? const Size(1280, 720),
          );
          await windowManager.show();
          await windowManager.focus();
          ref.read(canStartGridAnimationProvider.notifier).updateValue(true);
          break;
      }
    });

    final asyncConfig = ref.watch(configRepositoryProvider);
    final thumbnailHwnds = ref.watch(thumbnailGridHwndsProvider);
    final canStartAnimation = ref.watch(canStartGridAnimationProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            // --- Main Content ---
            asyncConfig.when(
              loading: () => const _LoadingWidget(),
              error: (err, stack) => Container(
                color: Colors.white,
                child: Text(
                  err.toString(),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              data: (config) =>
                  ActionRing(viewModel: ActionRingViewModel(config: config)),
            ),

            // --- ThumbnailGrid Overlay ---
            if (thumbnailHwnds != null && _mainAppHwnd != null)
              ThumbnailGrid(
                hwndList: thumbnailHwnds,
                destinationHwnd: _mainAppHwnd!,
                onSelect: (hwnd) {
                  ref.read(commandExecutorProvider).focusApp(hwnd);
                  ref.read(thumbnailGridHwndsProvider.notifier).hide();
                },
                onBackgroundTap: () {
                  ref.read(thumbnailGridHwndsProvider.notifier).hide();
                },
                canStartAnimation: canStartAnimation,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _initTray() async {
    final SystemTray systemTray = SystemTray();

    final iconPath = Platform.isWindows
        ? 'assets/app_icon.ico'
        : 'assets/app_icon.png';

    await systemTray.initSystemTray(
      title: "",
      iconPath: iconPath,
      toolTip: "Elite Ring",
    );

    // create context menu
    final Menu menu = Menu();
    await menu.buildFrom([
      MenuItemLabel(label: 'Refresh', onClicked: (menuItem) => _refresh()),
      MenuSeparator(),
      MenuItemLabel(label: 'Exit', onClicked: (menuItem) => _exit()),
    ]);

    await systemTray.setContextMenu(menu);

    systemTray.registerSystemTrayEventHandler((eventName) {
      if (eventName == "right-click") {
        systemTray.popUpContextMenu();
      }
    });
  }

  void _refresh() {
    ref.read(configRepositoryProvider.notifier).loadSettings();
    ref.read(isShowInputNotifierProvider.notifier).updateValue(false);
    ref.read(hoveredButtonIndexProvider.notifier).updateIndex(null);
    ref.read(executedButtonIndexProvider.notifier).updateIndex(null);
  }

  void _exit() {
    exit(0);
  }
}

class _LoadingWidget extends StatelessWidget {
  const _LoadingWidget();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: SizedBox(
          width: 50,
          height: 50,
          child: CircularProgressIndicator(strokeWidth: 7.0),
        ),
      ),
    );
  }
}

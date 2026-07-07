import 'package:elite_ring/data/providers.dart';
import 'package:elite_ring/data/settings_reposiroty.dart';
import 'package:elite_ring/platform/current_platform_services.dart';
import 'package:elite_ring/presentation/action_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:screen_retriever/screen_retriever.dart';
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

  final platformServices = createAppPlatformServices();
  await platformServices.initialize();

  runApp(
    ProviderScope(
      overrides: [
        appPlatformServicesProvider.overrideWithValue(platformServices),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return _MyAppState();
  }
}

class _MyAppState extends ConsumerState<MyApp> {
  Object? _windowSelectorDestinationId;

  @override
  void initState() {
    super.initState();
    _initTray();
    _initHotKey();

    ref.read(appPlatformServicesProvider).getWindowSelectorDestinationId().then(
      (id) {
        if (mounted) {
          setState(() {
            _windowSelectorDestinationId = id;
          });
        }
      },
    );
  }

  void _initHotKey() {
    ref
        .read(appPlatformServicesProvider)
        .registerActivationHotKey(
          onDown: () {
            ref.read(isShowInputNotifierProvider.notifier).updateValue(true);
          },
          onUp: () {
            ref.read(isShowInputNotifierProvider.notifier).updateValue(false);
          },
        );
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
    final windowSelectorWindows = ref.watch(windowSelectorWindowsProvider);
    final canStartAnimation = ref.watch(canStartGridAnimationProvider);
    final platformServices = ref.watch(appPlatformServicesProvider);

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

            // --- Window selector overlay ---
            if (windowSelectorWindows != null &&
                _windowSelectorDestinationId != null)
              platformServices.buildWindowSelector(
                windows: windowSelectorWindows,
                destinationId: _windowSelectorDestinationId!,
                onSelect: (window) {
                  ref.read(commandExecutorProvider).focusApp(window);
                  ref.read(windowSelectorWindowsProvider.notifier).hide();
                },
                onBackgroundTap: () {
                  ref.read(windowSelectorWindowsProvider.notifier).hide();
                },
                canStartAnimation: canStartAnimation,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _initTray() async {
    await ref
        .read(appPlatformServicesProvider)
        .initializeTray(onRefresh: _refresh, onExit: _exit);
  }

  void _refresh() {
    ref.read(configRepositoryProvider.notifier).loadSettings();
    ref.read(isShowInputNotifierProvider.notifier).updateValue(false);
    ref.read(hoveredButtonIndexProvider.notifier).updateIndex(null);
    ref.read(executedButtonIndexProvider.notifier).updateIndex(null);
  }

  void _exit() {
    ref.read(appPlatformServicesProvider).exitApplication();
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

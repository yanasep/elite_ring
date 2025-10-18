
import 'dart:io';

import 'package:elite_ring/data/providers.dart';
import 'package:elite_ring/data/settings_reposiroty.dart';
import 'package:elite_ring/presentation/action_ring.dart';
import 'package:elite_ring/util/global_hotkey_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_tray/system_tray.dart';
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

  // for hot reload
  globalHotKeyManager.unregisterAll();

  runApp(ProviderScope(child: MyApp()));

  // await Future.delayed(Duration(milliseconds: 100));
  // await windowManager.hide();
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});
  
  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return _MyAppState();
  }
}

class _MyAppState extends ConsumerState<MyApp> {

  @override
  void initState() {
    super.initState();
    _initTray();

    globalHotKeyManager.registerHotKey([0x73], (event) { // F4 key
      if (event == ComboEventType.down) {
        ref.read(isShowInputNotifierProvider.notifier).updateValue(true);
      } else if (event == ComboEventType.up) {
        ref.read(isShowInputNotifierProvider.notifier).updateValue(false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final asyncConfig = ref.watch(configRepositoryProvider);

    if (asyncConfig.isLoading) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(
            child: SizedBox(
              width: 50,
              height: 50,
              child: CircularProgressIndicator(strokeWidth: 7.0),
            ),
          ),
        ),
      );
    }
    
    // ref.listen(ringControllerProvider, (_, state) => state.showSnackbarOnError(context));

    if (asyncConfig.hasError) {
      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(content: Text(asyncConfig.toString()))
      // );
      // return SizedBox();
      
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Text(asyncConfig.error.toString(), style: TextStyle(fontSize: 14))
      );
    }

    var config = asyncConfig.requireValue;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ActionRing(viewModel: ActionRingViewModel(config: config)),
    );
  }
  
  Future<void> _initTray() async {
    final SystemTray systemTray = SystemTray();
    
    final iconPath = Platform.isWindows ? 'assets/tray_icon.ico' : 'assets/tray_icon.png';

    await systemTray.initSystemTray(
      title: "",
      iconPath: iconPath,
      toolTip: "Elite Ring",
    );
    
    // create context menu
    final Menu menu = Menu();
    await menu.buildFrom([
      MenuItemLabel(label: 'Refresh', onClicked: (menuItem) => _refresh()),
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
}
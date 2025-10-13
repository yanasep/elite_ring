
import 'dart:io';

import 'package:elite_ring/data/settings_reposiroty.dart';
import 'package:elite_ring/presentation/action_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await windowManager.ensureInitialized();
  // WindowOptions windowOptions = const WindowOptions(
  //   skipTaskbar: true,
  // );
  // windowManager.waitUntilReadyToShow(windowOptions);

  runApp(ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});
  
  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return _MyAppState();
  }
}

class _MyAppState extends ConsumerState<MyApp> with TrayListener {

  @override
  void initState() {
    trayManager.addListener(this);
    super.initState();
    _initTray();
  }

  @override
  void dispose() {
    trayManager.removeListener(this);
    super.dispose();
  }
  
  Future<void> _initTray() async {
    // Set the tray icon
    await trayManager.setIcon(
      Theme.of(context).platform == TargetPlatform.windows 
        ? 'assets/tray_icon.ico' 
        : 'assets/tray_icon.png',
    );

    // Define the context menu for the tray icon
    Menu menu = Menu(
      items: [
        MenuItem(key: 'show_window', label: 'Show Window'),
        MenuItem.separator(),
        MenuItem(key: 'exit_app', label: 'Exit App'),
      ],
    );
    await trayManager.setContextMenu(menu);

    // final SystemTray systemTray = SystemTray();
    
    // // final iconPath = p.join(Directory.current.path, 'assets/tray_icon.ico');
    // final iconPath = 'windows/runner/resources/app_icon.ico';
        
    // print('Tray icon path: $iconPath');
    // await systemTray.initSystemTray(
    //   title: "system tray",
    //   iconPath: iconPath,
    //   toolTip: "How to use system tray with Flutter",
    // );

    // // create context menu
    // var menuItems = [
    //   MenuItem(label: 'Show', onClicked: () => print("Show")),
    //   MenuItem(label: 'Hide', onClicked: () => print("Hide")),
    //   MenuItem(label: 'Exit', onClicked: () => print("Close")),
    // ];

    // // set context menu
    // await systemTray.setContextMenu(menuItems);

    // systemTray.registerSystemTrayEventHandler((eventName) {
    //   if (eventName == "leftMouseDown") {
    //   } else if (eventName == "leftMouseUp") {
    //     // _appWindow.show();
    //   }
    // });
  }

  @override
  Widget build(BuildContext context) {
    final asyncConfig = ref.watch(configRepositoryProvider);

    if (asyncConfig.isLoading) {
      return CircularProgressIndicator();
    }
    
    // ref.listen(ringControllerProvider, (_, state) => state.showSnackbarOnError(context));

    if (asyncConfig.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(asyncConfig.toString()))
      );
      return SizedBox();
    }

    var config = asyncConfig.requireValue;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ActionRing(viewModel: ActionRingViewModel(config: config)),
    );
  }
  
  // MouseUpはWindowsでは呼ばれないらしい
  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    if (menuItem.key == 'show_window') {
      // Logic to show or restore your app window
      // (You might use window_manager package for this)
    } else if (menuItem.key == 'exit_app') {
      // Logic to exit the application
      // For example: SystemNavigator.pop() or exit(0)
    }
  }
}
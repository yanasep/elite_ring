// import 'dart:convert';
// import 'dart:io';

// import 'package:elite_ring/action_ring.dart';
// import 'package:elite_ring/domain/settings.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:hotkey_manager/hotkey_manager.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:screen_retriever/screen_retriever.dart';
// import 'package:window_manager/window_manager.dart';

// final appManager = AppManager.instance;

// class AppManager {
//   static final AppManager instance = AppManager._();

//   AppManager._();

//   Future initAsync() async {
    
//     WidgetsFlutterBinding.ensureInitialized();
//     await windowManager.ensureInitialized();

//     await windowManager.waitUntilReadyToShow(
//       const WindowOptions(
//         size: Size(300, 300),
//         backgroundColor: Colors.transparent,
//         skipTaskbar: false,
//         titleBarStyle: TitleBarStyle.hidden,
//       ),
//       () async => await windowManager.hide(),
//     );

//     final hotKey = HotKey(
//       key: LogicalKeyboardKey.f4,
//       modifiers: [],
//     );

//     await hotKeyManager.register(
//       hotKey,
//       keyDownHandler: (_) => show(),
//     );

//     runApp(const MyApp());
//   }

//   void hide() {
//     windowManager.hide();
//   }

//   void show() async {
//     bool visible = await windowManager.isVisible();
//     if (visible) {
//       hide();
//     } else {
//       final mouse = await screenRetriever.getCursorScreenPoint();
//       const menuSize = Size(300, 300);
//       await windowManager.setSize(menuSize);
//       await windowManager.setPosition(
//         Offset(mouse.dx - menuSize.width / 2, mouse.dy - menuSize.height / 2),
//       );
//       await windowManager.show();
//       await windowManager.focus();
//     }
//   }

//   Future<RingSettings> loadRingData() async {

//     final dir = await getApplicationDocumentsDirectory();
//     final file = File('${dir.path}/elite_ring/config.json');
//     if (await file.exists()) {
//       final jsonStr = await file.readAsString();
//       final data = jsonDecode(jsonStr);
//       double radius = (data['radius'] ?? 100).toDouble();
//       var actionsList = data['actions'] as List;
//       var actions = await Future.wait(actionsList.map((a) async {
//         var icon = await _loadIcon(a['label']);
//         return ActionSettings(
//                 icon: icon,
//                 label: a['label'],
//                 command: a['command'] ?? "",
//                 args: (a['args'] as List?)?.cast<String>() ?? []
//                 );
//       }).toList());

//       return RingSettings(actions: actions, radius: radius);
//     }

//     return RingSettings(actions: []);
//   }
  
//   Future<IconData> _loadIcon(String name) async {
//     int? codePoint = int.tryParse(name);
//     if (codePoint != null) {
//       return IconData(codePoint, fontFamily: 'MaterialIcons');
//     }

//     // TODO: load from file

//     return Icons.blur_circular;
//   }
// }

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return const MaterialApp(
//       debugShowCheckedModeBanner: false,
//       home: ActionRing(),
//     );
//   }
// }
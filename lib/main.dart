import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:path_provider/path_provider.dart';
// import 'package:url_launcher/url_launcher.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  await windowManager.waitUntilReadyToShow(
    const WindowOptions(
      size: Size(300, 300),
      backgroundColor: Colors.transparent,
      skipTaskbar: true,
      titleBarStyle: TitleBarStyle.hidden,
    ),
    () async => await windowManager.hide(),
  );

  final hotKey = HotKey(
    key: LogicalKeyboardKey.space,
    modifiers: [HotKeyModifier.control, HotKeyModifier.alt],
  );

  await hotKeyManager.register(
    hotKey,
    keyDownHandler: (_) async {
      bool visible = await windowManager.isVisible();
      if (visible) {
        await windowManager.hide();
      } else {
        final mouse = await screenRetriever.getCursorScreenPoint();
        const menuSize = Size(300, 300);
        await windowManager.setSize(menuSize);
        await windowManager.setPosition(
          Offset(mouse.dx - menuSize.width / 2, mouse.dy - menuSize.height / 2),
        );
        await windowManager.show();
        await windowManager.focus();
      }
    },
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ActionRing(),
    );
  }
}

class ActionRing extends StatefulWidget {
  const ActionRing({super.key});
  @override
  State<ActionRing> createState() => _ActionRingState();
}

class _ActionRingState extends State<ActionRing>
    with SingleTickerProviderStateMixin, WindowListener {
  late AnimationController _controller;
  List<_Action> _actions = [];
  double _radius = 100;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    windowManager.addListener(this);
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/elite_ring/config.json');
    if (await file.exists()) {
      final jsonStr = await file.readAsString();
      final data = jsonDecode(jsonStr);
      _radius = (data['radius'] ?? 100).toDouble();
      _actions = (data['actions'] as List)
          .map((a) => _Action(
                icon: _iconFromName(a['icon']),
                label: a['label'],
                command: a['command'] ?? "",
                onTap: () => _executeCommand(a['command']),
              ))
          .toList();    
      } else {
        // // fallback default
        // _actions = [
        //   _Action(icon: Icons.copy, label: "Copy", onTap: () {}),
        //   _Action(icon: Icons.paste, label: "Paste", onTap: () {}),
        //   _Action(icon: Icons.close, label: "Close", onTap: () async => windowManager.hide()),
        // ];
    }
    setState(() => _loading = false);
    _controller.forward();
  }

  IconData _iconFromName(String name) {
    switch (name) {
      case 'content_copy':
        return Icons.content_copy;
      case 'open_in_browser':
        return Icons.open_in_browser;
      case 'folder':
        return Icons.folder;
      case 'close':
        return Icons.close;
      default:
        return Icons.blur_circular;
    }
  }

  Future<void> _executeCommand(String? command) async {
    if (command == null || command.isEmpty) return;
    if (command == 'close') {
      await windowManager.hide();
      return;
    }

    if (command.startsWith('http://') || command.startsWith('https://')) {
      // URLを開く
      // await launchUrl(Uri.parse(command), mode: LaunchMode.externalApplication);
    } else if (Directory(command).existsSync()) {
      // フォルダを開く
      await Process.start('explorer', [command]);
    } else {
      // コマンド実行
      try {
        await Process.start('cmd', ['/c', command], runInShell: true);
      } catch (e) {
        debugPrint('Command failed: $e');
      }
    }

    await windowManager.hide();
  }

  @override
  void dispose() {
    _controller.dispose();
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowFocus() {
    // ESCキーで閉じる
    RawKeyboard.instance.addListener(_handleKey);
  }

  @override
  void onWindowBlur() {
    RawKeyboard.instance.removeListener(_handleKey);
  }

  void _handleKey(RawKeyEvent e) async {
    if (e is RawKeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
      await windowManager.hide();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SizedBox();

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () async => await windowManager.hide(),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final opacity = CurvedAnimation(
            parent: _controller,
            curve: Curves.easeOut,
          ).value;
          final rotation = Tween<double>(begin: -pi / 4, end: 0).transform(opacity);

          return Opacity(
            opacity: opacity,
            child: Transform.rotate(
              angle: rotation,
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // 中央アイコン
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withOpacity(0.8),
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(color: Colors.blueAccent, blurRadius: 20)
                        ],
                      ),
                      child: const Icon(Icons.blur_circular,
                          color: Colors.white, size: 40),
                    ),
                    // アクションボタン
                    for (int i = 0; i < _actions.length; i++)
                      _AnimatedRingButton(
                        action: _actions[i],
                        angle: (2 * pi / _actions.length) * i,
                        radius: _radius * opacity,
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// =========================================================
// ホバー対応リングボタン
// =========================================================
class _AnimatedRingButton extends StatefulWidget {
  final _Action action;
  final double angle;
  final double radius;

  const _AnimatedRingButton({
    required this.action,
    required this.angle,
    required this.radius,
  });

  @override
  State<_AnimatedRingButton> createState() => _AnimatedRingButtonState();
}

class _AnimatedRingButtonState extends State<_AnimatedRingButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final offset = Offset(
      cos(widget.angle) * widget.radius,
      sin(widget.angle) * widget.radius,
    );

    return Transform.translate(
      offset: offset,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.action.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            width: _hovered ? 70 : 56,
            height: _hovered ? 70 : 56,
            decoration: BoxDecoration(
              color: _hovered
                  ? Colors.blueAccent.withOpacity(0.9)
                  : Colors.black.withOpacity(0.7),
              shape: BoxShape.circle,
              boxShadow: [
                if (_hovered)
                  const BoxShadow(
                      color: Colors.blueAccent, blurRadius: 20, spreadRadius: 2),
              ],
            ),
            child: Icon(
              widget.action.icon,
              color: Colors.white,
              size: _hovered ? 32 : 28,
            ),
          ),
        ),
      ),
    );
  }
}

class _Action {
  final IconData icon;
  final String label;
  final String command;
  final VoidCallback onTap;
  _Action({
    required this.icon,
    required this.label,
    required this.command,
    required this.onTap,
  });
}

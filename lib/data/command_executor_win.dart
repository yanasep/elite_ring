import 'dart:io';

import 'package:elite_ring/data/command_arg.dart';
import 'package:elite_ring/data/command_executor.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/util/win_monitor_utility.dart';
import 'package:elite_ring/util/win_toast_utility.dart';
import 'package:elite_ring/util/win_utility.dart';
import 'package:flutter/foundation.dart';

class CommandExecutorWindows implements CommandExecutor {
  @override
  void execute(Map<String, dynamic> args) async {
    try {
      final arg = CommandArg(args);
      arg.addProcessor((x) => x.replaceAll(CommandArgKeyword.defaultBrowserExe, getDefaultBrowserExePath()));
      arg.addProcessor((x) => x.replaceAll(CommandArgKeyword.homeDir, Platform.environment['USERPROFILE'] ?? ''));

      final type = arg.get('type');
      switch (type) {
        case 'app':
          _executeApp(arg);
          break;
        default:
          debugPrint('Unknown command type: $type');
          final message = type == null ? 'Action type not specified' : 'Invalid action type: $type';
          showToast('Action failed', message);
          break;
      }
    } catch (e) {
      debugPrint('Command execution failed.');
      debugPrint(e.toString());
    }
  }

  void _executeApp(CommandArg arg) async {
    if (!Platform.isWindows) throw Exception();
    
    final mouseMonitorIndex = getMouseMonitorIndex();

    List<int> hwnds = [];
    final className = arg.get('class');
    final exeName = arg.get('exe');
    if (className != null) {
      hwnds = findWindowsByClass(className);
    }
    else if (exeName != null) {
      hwnds = findWindowsByExeName(exeName);
    }

    int hwnd = 0;
    if (hwnds.length == 1) {
      hwnd = hwnds[0];
    }
    else if (hwnds.isNotEmpty) {
      hwnd = await _selectWindow(hwnds);
    }

    if (hwnd != 0) {
      bringWindowToFront(hwnd);
    }
    else {
      debugPrint("Window not found. Running a new process.");
      final runTarget = arg.get('run_target');
      if (runTarget != null) {
        final process = await Process.start(runTarget, []);
        hwnd = await waitForProcessHwnd(process.pid);
      }
    }

    moveWindowToMonitor(hwnd, targetMonitorIndex: mouseMonitorIndex);
  }

  Future<int> _selectWindow(List<int> hwnds) {

    // await showThumbGrid(hwnds);
    // final destHwnd = await windowManager.getNativeWindowHandle();
    // // hwndList は他のアプリウィンドウのハンドル一覧
    // return ThumbnailGrid(
    //   hwndList: hwndList,
    //   destinationHwnd: destHwnd,
    //   onSelect: (hwnd) {
    //     print('Selected window: $hwnd');
    //   },
    // );
    return Future.value(hwnds[0]);
  }

  /// 指定プロセスのwindowが取得できるまで待つ
  Future<int> waitForProcessHwnd(int pid, {Duration timeout = const Duration(seconds: 10)}) async {

    // ウィンドウ出現待機ループ
    final stopwatch = Stopwatch()..start();
    int hwnd = 0;

    while (stopwatch.elapsed < timeout) {
      hwnd = findWindowForPid(pid);
      if (hwnd != 0) break;
      await Future.delayed(const Duration(milliseconds: 200));
    }

    if (hwnd == 0) {
      debugPrint('wait window timeout');
      return 0;
    }

    debugPrint('Found window handle: 0x${hwnd.toRadixString(16)}');
    return hwnd;
  }
}

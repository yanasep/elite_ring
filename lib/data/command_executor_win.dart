import 'dart:io';

import 'package:elite_ring/data/command_arg.dart';
import 'package:elite_ring/data/command_executor.dart';
import 'package:elite_ring/util/win_monitor_utility.dart';
import 'package:elite_ring/util/win_utility.dart';
import 'package:flutter/foundation.dart';
import 'package:win32/win32.dart';

class CommandExecutorWindows implements CommandExecutor {
  @override
  void execute(CommandArg arg) async {
    if (!Platform.isWindows) throw Exception();

    // コピー
    arg = CommandArg.from(arg);
    arg.addProcessor((x) => x.replaceAll('{browserExe}', getDefaultBrowserExePath()));

    int hwnd = 0;
    final className = arg.get('class');
    final exeName = arg.get('exe');
    if (className != null) {
      hwnd = findWindowByClass(className);
    }
    else if (exeName != null) {
      final hwnds = findWindowsByExePath(exeName);
      if (hwnds.isNotEmpty) {
        hwnd = hwnds.first;
      }
    }

    if (hwnd != 0) {
      debugPrint("Window found with handle: $hwnd. Focusing it.");
      // if (IsIconic(hwnd)) {
      //   ShowWindow(hwnd, SW_RESTORE);
      // }
      ShowWindow(hwnd, SW_MINIMIZE);
      ShowWindow(hwnd, SW_RESTORE);
      // SetActiveWindow(hwnd);
      // SetForegroundWindow(hwnd);
      debugPrint("set active ${GetForegroundWindow()}");

      await Future.delayed(const Duration(milliseconds: 1500));
    }
    else {
      debugPrint("Window not found. Running a new process.");
      final runTarget = arg.get('run_target');
      if (runTarget != null) {
        final process = await Process.start(runTarget, []);
        hwnd = await waitForProcessHwnd(process.pid);
      }
    }

    if (GetForegroundWindow() == hwnd) {
      final mouseMon = getMouseMonitorIndex();
      final windowMon = getMonitorIndex(hwnd);
      if (mouseMon != windowMon) {
        bool moveRight;
        int moveCount;
        if (mouseMon > windowMon) {
          moveRight = true;
          moveCount = mouseMon - windowMon;
        }
        else {
          moveRight = false;
          moveCount = windowMon - mouseMon;
        }
        moveActiveWindowToNextMonitor(moveRight: moveRight, count: moveCount);
      }
      // moveWindowToMonitor(hwnd, targetMonitorIndex: mouseMon);
    }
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
      throw Exception('タイムアウト: ウィンドウが見つかりませんでした。');
    }

    debugPrint('Found window handle: 0x${hwnd.toRadixString(16)}');
    return hwnd;
  }

  // static void _runCommand(String command, List<String> args) async {
  //   try {
  //     if (command.startsWith('http://') || command.startsWith('https://')) {
  //       // On Windows, 'start' command can open URLs.
  //       await Process.start('cmd', ['/c', 'start', command], runInShell: true);
  //     } else if (await Directory(command).exists()) {
  //       // Open a folder
  //       await Process.start('explorer', [command]);
  //     } else {
  //       // Execute a file or command
  //       await Process.start(command, args, runInShell: false);
  //     }
  //   } catch (e) {
  //     debugPrint('Command execution failed: $e');
  //   }
  // }
  
  

}

import 'dart:ffi';
import 'dart:io';

import 'package:elite_ring/data/command_arg.dart';
import 'package:elite_ring/data/command_executor.dart';
import 'package:elite_ring/util/win_utility.dart';
import 'package:flutter/foundation.dart';
import 'package:win32/win32.dart';

class CommandExecutorWindows implements CommandExecutor {
  @override
  void execute(CommandArg arg) async {

    arg.addProcessor((x) => x.replaceAll('{browserExe}', getDefaultBrowserExePath()));
    
    if (Platform.isWindows) {
      int hwnd = 0;
      final className = arg.get('class');
      final exeName = arg.get('exe');
      if (className != null) {
        final windowNamePtr = TEXT(className);
        hwnd = FindWindow(windowNamePtr, nullptr);
        free(windowNamePtr);
      }
      else if (exeName != null) {
        final hwnds = findWindowsByExePath(exeName);
        debugPrint("found $hwnds");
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
        print("set active ${GetForegroundWindow()}");
        return;
      }
    }

    final runTarget = arg.get('run_target');
    if (runTarget != null) {
      Process.start(runTarget, []);
    }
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

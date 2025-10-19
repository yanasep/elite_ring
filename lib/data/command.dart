import 'dart:ffi';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:win32/win32.dart';

abstract final class CommandExecutor {
  static void execute(String command, List<String> args) async {

    debugPrint("Execute: $command, Args: $args");

    if (Platform.isWindows) {
      final windowNamePtr = TEXT("Notepad");
      final hwnd = FindWindow(windowNamePtr, nullptr);
      free(windowNamePtr);

      if (hwnd != 0) {
        // Window found, bring it to the foreground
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

    // If no window title is provided, or if the window is not found,
    // or if not on Windows, execute the command.
    _runCommand("notepad.exe", args);
  }

  static void _runCommand(String command, List<String> args) async {
    try {
      if (command.startsWith('http://') || command.startsWith('https://')) {
        // On Windows, 'start' command can open URLs.
        await Process.start('cmd', ['/c', 'start', command], runInShell: true);
      } else if (await Directory(command).exists()) {
        // Open a folder
        await Process.start('explorer', [command]);
      } else {
        // Execute a file or command
        await Process.start(command, args, runInShell: false);
      }
    } catch (e) {
      debugPrint('Command execution failed: $e');
    }
  }
}

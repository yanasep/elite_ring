import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:win32/win32.dart';
import 'package:win32_registry/win32_registry.dart';

abstract final class CommandExecutor {
  static void execute(Map<String, dynamic> command) async {
    
    String? getArg(String key) {
      var arg = command[key] as String?;
      if (arg == null) return null;
      arg = arg.replaceAll('{browserExe}', getDefaultBrowserExePath());
      return arg;
    }

    debugPrint("Execute: $command");

    if (Platform.isWindows) {
      int hwnd = 0;
      final className = getArg('class');
      final exeName = getArg('exe');
      if (className != null) {
        final windowNamePtr = TEXT(className);
        hwnd = FindWindow(windowNamePtr, nullptr);
        free(windowNamePtr);
      }
      else if (exeName != null) {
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

    final runTarget = getArg('run_target');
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

  // static int _getWindowByExe(String exe) {
  //   EnumWindows(lpEnumFunc, lParam)
  // }

    /// exeファイル名を指定してWindowハンドルを探す
  static int? findWindowByExeName(String exeName) {
    // final pidList = _getProcessIdsByExeName(exeName);
    // if (pidList.isEmpty) return null;

    final enumProc = Pointer.fromFunction<WNDENUMPROC>(_enumWindowsProc, 0);
    EnumWindows(enumProc, 0);

    // 保存用静的変数を使う
    // _targetPids = pidList;

    return _foundHwnd;
  }

  // 内部的に使う変数
  // static List<int> _targetPids = [];
  static int? _foundHwnd;

  static int _enumWindowsProc(int hwnd, int lParam) {
    final pidPtr = calloc<Uint32>();
    GetWindowThreadProcessId(hwnd, pidPtr);
    final pid = pidPtr.value;
    calloc.free(pidPtr);

    // if (_targetPids.contains(pid) && IsWindowVisible(hwnd) != 0) {
    //   _foundHwnd = hwnd;
    //   return 0; // 列挙を停止
    // }

    return 1; // 続行
  }
  
  // /// exe名からPIDを取得
  // static List<int> _getProcessIdsByExeName(String exeName) {
  //   final snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  //   if (snapshot == INVALID_HANDLE_VALUE) return [];

  //   final processEntry = calloc<PROCESSENTRY32>();
  //   processEntry.ref.dwSize = sizeOf<PROCESSENTRY32>();

  //   final result = <int>[];
  //   if (Process32First(snapshot, processEntry) != 0) {
  //     do {
  //       final name = processEntry.ref.szExeFile.cast<Utf8>().toDartString();
  //       if (name.toLowerCase() == exeName.toLowerCase()) {
  //         result.add(processEntry.ref.th32ProcessID);
  //       }
  //     } while (Process32Next(snapshot, processEntry) != 0);
  //   }

  //   CloseHandle(snapshot);
  //   calloc.free(processEntry);

  //   return result;
  // }
  
  static String getDefaultBrowserExePath() {
    try {
      // const keyPath = r'Software\Microsoft\Windows NT\CurrentVersion';
      // const keyPath = r'Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.htm\UserChoice';
      const keyPath = r'Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice';
      var key = Registry.openPath(RegistryHive.currentUser, path: keyPath);
      final progId = key.getStringValue('ProgId');
      key.close();
      key = Registry.openPath(RegistryHive.classesRoot, path: progId! + r'\shell\open\command');
      var exePath = key.getStringValue('');
      key.close();

      exePath = exePath?.split('"')[1];
      return exePath!;
    }
    catch (e) {
      debugPrint('Failed to get default browser: $e');
      return '';
    }
  }
}

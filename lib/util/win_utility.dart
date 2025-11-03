
import 'dart:ffi';

import 'package:elite_ring/util/rect_int.dart';
import 'package:elite_ring/util/win_animation_utility.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:win32/win32.dart';
import 'package:win32_registry/win32_registry.dart';
import 'package:path/path.dart' as p;

int findWindowByClass(String className) {
  final windowNamePtr = TEXT(className);
  final hwnd = FindWindow(windowNamePtr, nullptr);
  free(windowNamePtr);
  return hwnd;
}

/// hwndからexeファイル名を取得
String getExePathFromHwnd(int hwnd) {
  final processIdPtr = calloc<Uint32>();

  // 1️⃣ HWND からプロセスIDを取得
  GetWindowThreadProcessId(hwnd, processIdPtr);
  final processId = processIdPtr.value;
  calloc.free(processIdPtr);

  if (processId == 0) {
    throw Exception('プロセスIDを取得できませんでした。');
  }

  // 2️⃣ プロセスを開く
  final processHandle = OpenProcess(
    PROCESS_QUERY_INFORMATION | PROCESS_VM_READ,
    FALSE,
    processId,
  );

  if (processHandle == NULL) {
    throw Exception('プロセスを開けませんでした。');
  }

  // 3️⃣ ファイル名を取得
  final buffer = wsalloc(MAX_PATH);
  final len = GetModuleFileNameEx(processHandle, NULL, buffer, MAX_PATH);

  String exePath;
  if (len > 0) {
    exePath = buffer.toDartString();
  } else {
    exePath = '';
  }

  // 後処理
  free(buffer);
  CloseHandle(processHandle);

  if (exePath.isEmpty) {
    throw Exception('実行ファイル名を取得できませんでした。');
  }

  return exePath;
}

/// 指定exe名の全てのウィンドウのhwndを取得
List<int> findWindowsByExeName(String targetExeName) {
  final hwndList = <int>[];
  final targetExe = p.basename(targetExeName.toLowerCase());

  final enumProc = Pointer.fromFunction<WNDENUMPROC>(_enumWindowProc, 0);
  final param = calloc<Uint64>();

  _EnumWindowsStore.hwndList = hwndList;
  _EnumWindowsStore.targetExe = targetExe;

  EnumWindows(enumProc, param.address);
  calloc.free(param);

  return hwndList;
}

int _enumWindowProc(int hwnd, int lParam) {
  // if (IsWindowVisible(hwnd) == 0 || IsIconic(hwnd) == 0) {
  //   return TRUE;
  // }
  if (IsWindowVisible(hwnd) == 0) {
    return TRUE;
  }

  final processIdPtr = calloc<Uint32>();
  GetWindowThreadProcessId(hwnd, processIdPtr);
  final processId = processIdPtr.value;
  calloc.free(processIdPtr);

  final processHandle = OpenProcess(
    PROCESS_QUERY_INFORMATION | PROCESS_VM_READ,
    FALSE,
    processId,
  );

  if (processHandle == NULL) {
    return TRUE;
  }

  final buffer = wsalloc(MAX_PATH);
  final len = GetModuleFileNameEx(processHandle, NULL, buffer, MAX_PATH);

  if (len > 0) {
    final exeName = p.basename(buffer.toDartString().toLowerCase());

    if (exeName == _EnumWindowsStore.targetExe) {
      _EnumWindowsStore.hwndList.add(hwnd);
    }
  }
  else {
    debugPrint("no windows");
  }

  free(buffer);
  CloseHandle(processHandle);

  return TRUE; // 続行
}

/// 内部共有用ストア
class _EnumWindowsStore {
  static List<int> hwndList = [];
  static String targetExe = '';
}

String getWindowTitle(int hwnd) {
    final titleBuffer = wsalloc(MAX_PATH);
    GetWindowText(hwnd, titleBuffer, 256);
    final title = titleBuffer.toDartString();
    free(titleBuffer);
    return title;
}

/// デフォルトブラウザのexe名を取得
String getDefaultBrowserExePath() {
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

// 一時的に結果を格納する変数
int _pidFoundHwnd = 0;
int _pidTargetPid = 0;

/// 指定PIDのトップレベルウィンドウを検索
int findWindowForPid(int targetPid) {
  _pidFoundHwnd = 0;
  _pidTargetPid = targetPid;

  final callbackPtr =
      Pointer.fromFunction<WNDENUMPROC>(_enumWindowsProc, FALSE);
  EnumWindows(callbackPtr, 0);

  return _pidFoundHwnd;
}

int _enumWindowsProc(int hwnd, int lParam) {
  final pidPtr = calloc<Uint32>();
  GetWindowThreadProcessId(hwnd, pidPtr);
  final pid = pidPtr.value;
  calloc.free(pidPtr);

  if (pid == _pidTargetPid && IsWindowVisible(hwnd) != 0) {
    _pidTargetPid = hwnd;
    return FALSE; // 停止
  }
  return TRUE; // 続行
}

/// 指定ウィンドウをアクティブに
void bringWindowToFront(int hwnd) {
  final fgThread = GetWindowThreadProcessId(GetForegroundWindow(), nullptr);
  final myThread = GetCurrentThreadId();

  // 入力スレッドを一時的に共有
  AttachThreadInput(myThread, fgThread, TRUE);

  // ウィンドウを前面に表示
  if (IsIconic(hwnd) != 0) ShowWindow(hwnd, SW_RESTORE);
  ShowWindow(hwnd, SW_SHOW);
  SetWindowPos(hwnd, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE);
  SetForegroundWindow(hwnd);
  SetFocus(hwnd);
  SetActiveWindow(hwnd);

  AttachThreadInput(myThread, fgThread, FALSE);
}

void restoreWithoutAnimation(int hwnd) {
  overrideAnimationScope(false, () {
    ShowWindow(hwnd, SW_RESTORE);
  });
}

void maximizeWithoutAnimation(int hwnd) {
  overrideAnimationScope(false, () {
    ShowWindow(hwnd, SW_MAXIMIZE);
  });
}

RectInt getWinRect(int hwnd) {
  final rectPtr = calloc<RECT>(); 
  GetWindowRect(hwnd, rectPtr);
  final result = RectInt(rectPtr.ref.left, rectPtr.ref.top, rectPtr.ref.right, rectPtr.ref.bottom);
  calloc.free(rectPtr);
  return result;
}
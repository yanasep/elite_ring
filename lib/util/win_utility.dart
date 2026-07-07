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

List<int> findWindowsByFilter(
  bool Function(String className, String exePath) filter,
) {
  return findWindows((hwnd) => filterByClassAndExe(hwnd, filter));
}

List<int> findWindowsByClass(String className) {
  return findWindows((hwnd) => isClassName(hwnd, className));
}

/// 指定exe名の全てのウィンドウのhwndを取得
List<int> findWindowsByExeName(String targetExeName) {
  return findWindows((hwnd) => isExeName(hwnd, targetExeName));
}

List<int> findWindows(bool Function(int) filter) {
  final hwndList = <int>[];

  final enumProc = Pointer.fromFunction<WNDENUMPROC>(_enumWindowProc, 0);
  final param = calloc<Uint64>();

  _EnumWindowsStore.hwndList = hwndList;
  _EnumWindowsStore.filter = filter;

  EnumWindows(enumProc, param.address);
  calloc.free(param);

  return hwndList;
}

int _enumWindowProc(int hwnd, int lParam) {
  if (IsWindow(hwnd) == FALSE || IsMenu(hwnd) == TRUE) {
    return TRUE;
  }
  if (IsWindowVisible(hwnd) == FALSE) {
    return TRUE;
  }
  // 3. スタイルチェック
  // final style = GetWindowLongPtr(hwnd, GWL_STYLE);
  final exStyle = GetWindowLongPtr(hwnd, GWL_EXSTYLE);

  // if ((style & WS_OVERLAPPEDWINDOW) != WS_OVERLAPPEDWINDOW) return TRUE;
  if ((exStyle & WS_EX_TOOLWINDOW) != 0) return TRUE;

  // 4. 親ウィンドウを持たない（トップレベルウィンドウ）
  if (GetParent(hwnd) != 0) return TRUE;

  if (GetWindowTextLength(hwnd) == 0) {
    return TRUE;
  }
  // 自分自身のプロセスを除外
  final currentPid = GetCurrentProcessId();
  final hwndPidPtr = calloc<Uint32>();
  GetWindowThreadProcessId(hwnd, hwndPidPtr);
  final hwndPid = hwndPidPtr.value;
  calloc.free(hwndPidPtr);

  if (hwndPid == currentPid) return TRUE;

  final pvAttribute = calloc<Int32>();
  final cbAttribute = sizeOf<Int32>();

  final hr = DwmGetWindowAttribute(
    hwnd,
    DWMWA_CLOAKED,
    pvAttribute,
    cbAttribute,
  );
  final isCloaked = (hr == S_OK) && (pvAttribute.value != 0);

  free(pvAttribute);

  if (isCloaked) {
    return TRUE;
  }

  if (_EnumWindowsStore.filter(hwnd)) {
    _EnumWindowsStore.hwndList.add(hwnd);
  }

  return TRUE; // 続行
}

bool isExeName(int hwnd, String targetExeName) {
  final exePath = getExePathFromHwnd(hwnd);
  final exeName = exePath.isNotEmpty ? p.basename(exePath.toLowerCase()) : null;
  return exeName == p.basename(targetExeName.toLowerCase());
}

bool isClassName(int hwnd, String targetClassName) {
  final buffer = wsalloc(MAX_PATH);
  final len = GetClassName(hwnd, buffer, MAX_PATH);

  String className = len > 0 ? buffer.toDartString() : '';

  free(buffer);

  return className == targetClassName;
}

bool filterByClassAndExe(
  int hwnd,
  bool Function(String className, String exePath) filter,
) {
  // class
  final buffer = wsalloc(MAX_PATH);
  final len = GetClassName(hwnd, buffer, MAX_PATH);
  String className = len > 0 ? buffer.toDartString() : '';
  free(buffer);

  // exe
  final exePath = getExePathFromHwnd(hwnd);

  return filter(className, exePath);
}

/// 内部共有用ストア
class _EnumWindowsStore {
  static List<int> hwndList = [];
  static bool Function(int) filter = (_) => false;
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

  String exePath = len > 0 ? buffer.toDartString() : '';

  // 後処理
  free(buffer);
  CloseHandle(processHandle);

  if (exePath.isEmpty) {
    throw Exception('実行ファイル名を取得できませんでした。');
  }

  return exePath;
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
    const keyPath =
        r'Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice';
    var key = Registry.openPath(RegistryHive.currentUser, path: keyPath);
    final progId = key.getStringValue('ProgId');
    key.close();
    key = Registry.openPath(
      RegistryHive.classesRoot,
      path: progId! + r'\shell\open\command',
    );
    var exePath = key.getStringValue('');
    key.close();

    exePath = exePath?.split('"')[1];
    return exePath!;
  } catch (e) {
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

  final callbackPtr = Pointer.fromFunction<WNDENUMPROC>(
    _enumWindowsProc,
    FALSE,
  );
  EnumWindows(callbackPtr, 0);

  return _pidFoundHwnd;
}

int _enumWindowsProc(int hwnd, int lParam) {
  final pidPtr = calloc<Uint32>();
  GetWindowThreadProcessId(hwnd, pidPtr);
  final pid = pidPtr.value;
  calloc.free(pidPtr);

  if (pid == _pidTargetPid && IsWindowVisible(hwnd) != 0) {
    _pidFoundHwnd = hwnd;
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
  // SetForegroundWindow(hwnd);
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
  final result = RectInt(
    rectPtr.ref.left,
    rectPtr.ref.top,
    rectPtr.ref.right,
    rectPtr.ref.bottom,
  );
  calloc.free(rectPtr);
  return result;
}

void closeWindow(int hwnd) {
  PostMessage(hwnd, WM_CLOSE, 0, 0);
}

import 'dart:ffi';

import 'package:elite_ring/util/rect_int.dart';
import 'package:elite_ring/util/win_animation_utility.dart';
import 'package:elite_ring/util/win_shell_association_utility.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:win32/win32.dart';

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
  for (final protocol in const ['https', 'http']) {
    try {
      return queryAssociatedExecutable(protocol);
    } catch (error) {
      debugPrint('Failed to get the browser associated with $protocol: $error');
    }
  }

  return '';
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
///
/// トリガー入力は低レベルフックで握りつぶしているため、このプロセスは
/// フォアグラウンドロックの条件を満たさないことがある。拒否された場合は
/// ALTキー入力を注入してロックを解除してから再試行する。
void bringWindowToFront(int hwnd) {
  if (IsIconic(hwnd) != 0) ShowWindow(hwnd, SW_RESTORE);
  ShowWindow(hwnd, SW_SHOW);

  if (_trySetForeground(hwnd)) return;

  debugPrint('SetForegroundWindow was refused. Retrying after ALT input.');
  _injectAltKeyTap();
  if (_trySetForeground(hwnd)) return;

  debugPrint(
    'Failed to bring window 0x${hwnd.toRadixString(16)} to front. '
    'Foreground: 0x${GetForegroundWindow().toRadixString(16)}',
  );
}

/// 現在のフォアグラウンドスレッドと入力を共有した上で前面化を試みる
bool _trySetForeground(int hwnd) {
  final fgThread = GetWindowThreadProcessId(GetForegroundWindow(), nullptr);
  final myThread = GetCurrentThreadId();
  final attached =
      fgThread != 0 &&
      fgThread != myThread &&
      AttachThreadInput(myThread, fgThread, TRUE) != 0;

  try {
    SetWindowPos(hwnd, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE);
    SetForegroundWindow(hwnd);
  } finally {
    if (attached) AttachThreadInput(myThread, fgThread, FALSE);
  }

  return _isForegroundSameProcess(hwnd);
}

/// アプリ側がダイアログ等にフォーカスを移すことがあるため、
/// hwnd一致ではなくプロセス単位で判定する
bool _isForegroundSameProcess(int hwnd) {
  final foreground = GetForegroundWindow();
  if (foreground == 0) return false;
  if (foreground == hwnd) return true;

  return using((arena) {
    final targetPid = arena<Uint32>();
    final foregroundPid = arena<Uint32>();
    GetWindowThreadProcessId(hwnd, targetPid);
    GetWindowThreadProcessId(foreground, foregroundPid);
    return targetPid.value != 0 && targetPid.value == foregroundPid.value;
  });
}

/// ALTキーの押下・解放を注入し、このプロセスを直前の入力元にする
void _injectAltKeyTap() {
  // ユーザーがALTを押下中に解放を注入すると、ホットキー判定が崩れる
  if ((GetAsyncKeyState(VK_MENU) & 0x8000) != 0) return;

  final inputs = calloc<INPUT>(2);
  try {
    inputs[0].type = INPUT_KEYBOARD;
    inputs[0].ki.wVk = VK_MENU;
    inputs[1].type = INPUT_KEYBOARD;
    inputs[1].ki.wVk = VK_MENU;
    inputs[1].ki.dwFlags = KEYEVENTF_KEYUP;

    if (SendInput(2, inputs, sizeOf<INPUT>()) != 2) {
      debugPrint('SendInput failed: ${GetLastError()}');
    }
  } finally {
    calloc.free(inputs);
  }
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

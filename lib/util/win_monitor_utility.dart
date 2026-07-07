import 'dart:ffi';

import 'package:elite_ring/util/rect_int.dart';
import 'package:elite_ring/util/win_utility.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:win32/win32.dart';

// モニター情報クラス
class MonitorInfo {
  final int hMonitor;
  final RectInt rect;
  final bool primary;
  MonitorInfo(this.hMonitor, this.rect, this.primary);
}

late List<MonitorInfo> _monitors;

List<MonitorInfo> getAllMonitors() {
  _monitors = <MonitorInfo>[];

  // Pointer.fromFunction の型パラメータに MONITORENUMPROC を指定
  final callbackPtr = Pointer.fromFunction<MONITORENUMPROC>(
    _monitorEnumProc,
    0,
  );

  // EnumDisplayMonitors を呼ぶ
  final result = EnumDisplayMonitors(NULL, nullptr, callbackPtr, 0);
  if (result == 0) {
    final err = GetLastError();
    throw WindowsException(err);
  }

  return _monitors;
}

int _monitorEnumProc(
  int hMonitor,
  int hdcMonitor,
  Pointer<NativeType> lprcMonitor,
  int lParam,
) {
  final mi = calloc<MONITORINFO>();
  try {
    mi.ref.cbSize = sizeOf<MONITORINFO>();
    // hMonitor を使って詳細を取得
    final success = GetMonitorInfo(hMonitor, mi);
    if (success != 0) {
      // mi.ref.rcMonitor をコピーして保存
      final rc = mi.ref.rcMonitor;
      final rect = RectInt(rc.left, rc.top, rc.right, rc.bottom);
      final primary = (mi.ref.dwFlags & MONITORINFOF_PRIMARY) != 0;
      _monitors.add(MonitorInfo(hMonitor, rect, primary));
      // printRect(rect, "mon${_monitors.length}");
    }
  } finally {
    calloc.free(mi);
  }
  return TRUE; // 継続
}

// 現在マウスがいるモニターのインデックスを取得
int getMouseMonitorIndex() {
  final pt = calloc<POINT>();
  GetCursorPos(pt);

  final hMonitor = MonitorFromPoint(pt.ref, MONITOR_DEFAULTTONEAREST);
  calloc.free(pt);

  final monitors = getAllMonitors();

  for (int i = 0; i < monitors.length; i++) {
    if (monitors[i].hMonitor == hMonitor) {
      return i;
    }
  }

  return -1; // 見つからなかった場合
}

/// 指定したウィンドウ (HWND) が属するモニターのインデックスを取得
int getMonitorIndex(int hwnd) {
  final hMonitor = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
  final monitors = getAllMonitors();

  for (int i = 0; i < monitors.length; i++) {
    if (monitors[i].hMonitor == hMonitor) {
      return i;
    }
  }

  debugPrint("getMonitor: Monitor not found");
  return -1;
}

RectInt getMonitorRect(int hwnd) {
  final hMonitor = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
  final monitors = getAllMonitors();

  for (int i = 0; i < monitors.length; i++) {
    if (monitors[i].hMonitor == hMonitor) {
      return monitors[i].rect;
    }
  }

  debugPrint("getMonitor: Monitor not found");
  return RectInt(0, 0, 0, 0);
}

/// ウィンドウを指定のモニターに移動
void moveWindowToMonitor(int hwnd, {required int targetMonitorIndex}) {
  final currentMonitorIndex = getMonitorIndex(hwnd);
  if (currentMonitorIndex == targetMonitorIndex) return;

  // ウィンドウが最大化されているか確認
  final isMaximized = IsZoomed(hwnd) != 0;

  // 最大化されている場合は通常状態に戻す
  if (isMaximized) {
    restoreWithoutAnimation(hwnd);
  }

  // ウィンドウの現在位置を取得
  final rect = calloc<RECT>();
  GetWindowRect(hwnd, rect);

  final monitors = getAllMonitors();
  final nextMonitor = monitors[targetMonitorIndex];
  final currentMonitor = monitors[currentMonitorIndex];

  // ウィンドウサイズを維持して、左上位置を変更
  final width = rect.ref.right - rect.ref.left;
  final height = rect.ref.bottom - rect.ref.top;
  final topOffset = nextMonitor.rect.top - currentMonitor.rect.top;
  final leftOffset = nextMonitor.rect.left - currentMonitor.rect.left;

  // printRect(RectInt(rect.ref.left, rect.ref.top, rect.ref.right, rect.ref.bottom), "win\t\t");
  // printRect(currentMonitor.rect, "current Mon\t");
  // printRect(nextMonitor.rect, "target Mon\t");
  // printRect(RectInt(rect.ref.left + leftOffset, rect.ref.top + topOffset, rect.ref.left + leftOffset + width, rect.ref.top + topOffset + height), "result\t");

  SetWindowPos(
    hwnd,
    NULL,
    rect.ref.left + leftOffset,
    rect.ref.top + topOffset,
    width,
    height,
    SWP_NOZORDER,
  );

  calloc.free(rect);

  // 元々最大化されていたら戻す
  if (isMaximized) {
    maximizeWithoutAnimation(hwnd);
  }
}

void printRect(RectInt rect, String prefix) {
  debugPrint(
    "$prefix { left: ${rect.left}, top: ${rect.top}, right: ${rect.right}, bottom: ${rect.bottom} }",
  );
}

void moveActiveWindowToMonitor({required int targetMonitorIndex}) {
  int hwnd = GetActiveWindow();
  final windowMon = getMonitorIndex(hwnd);

  if (targetMonitorIndex == windowMon) return;
  if (targetMonitorIndex < 0) {
    debugPrint("Invalid target monitor index");
    return;
  }

  bool moveRight;
  int moveCount;
  if (targetMonitorIndex > windowMon) {
    moveRight = true;
    moveCount = targetMonitorIndex - windowMon;
  } else {
    moveRight = false;
    moveCount = windowMon - targetMonitorIndex;
  }

  moveActiveWindowToNextMonitor(moveRight: moveRight, count: moveCount);
}

/// アクティブWindowを隣のモニターに移動させる (Win + Shift + Arrow を送信する)
/// うまくいかない (権限的な問題？)
void moveActiveWindowToNextMonitor({required bool moveRight, int count = 1}) {
  if (count == 0) return;

  // 入力構造体を確保
  int inputLen = 4 + count * 2;
  final inputs = calloc<INPUT>(inputLen);

  // キーコード
  final arrow = moveRight ? VK_RIGHT : VK_LEFT;

  // 押下順序: Win ↓, Shift ↓, Arrow ↓, Arrow ↑, Shift ↑, Win ↑
  int index = 0;
  inputs[index].type = INPUT_KEYBOARD;
  inputs[index].ki.wVk = VK_LWIN;

  index++;
  inputs[index].type = INPUT_KEYBOARD;
  inputs[index].ki.wVk = VK_SHIFT;

  for (int i = 0; i < count; i++) {
    index++;
    inputs[index].type = INPUT_KEYBOARD;
    inputs[index].ki.wVk = arrow;

    index++;
    inputs[index].type = INPUT_KEYBOARD;
    inputs[index].ki.wVk = arrow;
    inputs[index].ki.dwFlags = KEYEVENTF_KEYUP;
  }

  index++;
  inputs[index].type = INPUT_KEYBOARD;
  inputs[index].ki.wVk = VK_SHIFT;
  inputs[index].ki.dwFlags = KEYEVENTF_KEYUP;

  index++;
  inputs[index].type = INPUT_KEYBOARD;
  inputs[index].ki.wVk = VK_LWIN;
  inputs[index].ki.dwFlags = KEYEVENTF_KEYUP;

  // 送信
  final result = SendInput(inputLen, inputs, sizeOf<INPUT>());
  calloc.free(inputs);

  if (result == 0) {
    debugPrint("SendInput failed: ${GetLastError()}");
  } else {
    debugPrint("SendInput succeeded $count");
  }
}

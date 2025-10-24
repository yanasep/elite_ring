
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:win32/win32.dart';

// モニター情報クラス
class MonitorInfo {
  final int hMonitor;
  final RECT rect;
  final bool primary;
  MonitorInfo(this.hMonitor, this.rect, this.primary);
}

final List<MonitorInfo> _monitors = <MonitorInfo>[];

List<MonitorInfo> getAllMonitors() {
   _monitors.clear();

  // Pointer.fromFunction の型パラメータに MONITORENUMPROC を指定
  final callbackPtr = Pointer.fromFunction<MONITORENUMPROC>(_monitorEnumProc, 0);

  // EnumDisplayMonitors を呼ぶ
  final result = EnumDisplayMonitors(NULL, nullptr, callbackPtr, 0);
  if (result == 0) {
    final err = GetLastError();
    throw WindowsException(err);
  }

  // 返す前にコピーを作る（外部から弄られないように）
  return List<MonitorInfo>.from(_monitors);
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
      final rect = mi.ref.rcMonitor;
      final primary = (mi.ref.dwFlags & MONITORINFOF_PRIMARY) != 0;
      _monitors.add(MonitorInfo(hMonitor, rect, primary));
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

  return -1; // 見つからなかった場合
}

/// アクティブWindowを隣のモニターに移動させる (Win + Shift + Arrow を送信する)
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
  }
  else {
    debugPrint("SendInput succeeded");
  }
}

// /// ウィンドウを指定のモニターに移動
// void moveWindowToMonitor(int hwnd, {required int targetMonitorIndex}) {
//   final monitors = getAllMonitors();

//   // ウィンドウの現在位置を取得
//   final rect = calloc<RECT>();
//   GetWindowRect(hwnd, rect);

//   final nextMonitor = monitors[targetMonitorIndex];

//   // ウィンドウサイズを維持して、左上位置を変更
//   final width = rect.ref.right - rect.ref.left;
//   final height = rect.ref.bottom - rect.ref.top;

//   SetWindowPos(
//     hwnd,
//     NULL,
//     nextMonitor.rect.left + 50, // 少し余白を持たせて配置
//     nextMonitor.rect.top + 50,
//     width,
//     height,
//     SWP_NOZORDER | SWP_NOACTIVATE,
//   );

//   calloc.free(rect);
// }
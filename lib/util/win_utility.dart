
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:win32/win32.dart';
import 'package:win32_registry/win32_registry.dart';
import 'package:path/path.dart' as p;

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
List<int> findWindowsByExePath(String targetExePath) {
  final hwndList = <int>[];
  final targetPathNorm = p.normalize(targetExePath.toLowerCase());

  final enumProc = Pointer.fromFunction<WNDENUMPROC>(_enumWindowProc, 0);
  final param = calloc<Uint64>();

  _EnumWindowsStore.hwndList = hwndList;
  _EnumWindowsStore.targetPathNorm = targetPathNorm;

  EnumWindows(enumProc, param.address);
  calloc.free(param);

  return hwndList;
}

int _enumWindowProc(int hwnd, int lParam) {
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
    final exePath = buffer.toDartString().toLowerCase();
    final normPath = p.normalize(exePath);
    if (normPath == _EnumWindowsStore.targetPathNorm && IsIconic(hwnd) != 0) {
      _EnumWindowsStore.hwndList.add(hwnd);
    }
  }

  free(buffer);
  CloseHandle(processHandle);

  return TRUE; // 続行
}

/// 内部共有用ストア
class _EnumWindowsStore {
  static List<int> hwndList = [];
  static String targetPathNorm = '';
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
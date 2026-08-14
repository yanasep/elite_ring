import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// Activates a packaged Windows application and returns its process ID.
int activateWindowsApplication(String appId) {
  if (!Platform.isWindows) {
    throw UnsupportedError('Windows application IDs require Windows.');
  }

  final initializedHere = !isComInitialized;
  if (initializedHere) {
    final result = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    if (FAILED(result)) throw WindowsException(result);
  }

  try {
    return using((arena) {
      final appIdPointer = appId.toNativeUtf16(allocator: arena);
      final processIdPointer = arena<Uint32>();
      final manager = ApplicationActivationManager.createInstance();

      try {
        final result = manager.activateApplication(
          appIdPointer,
          nullptr,
          AO_NONE,
          processIdPointer,
        );
        if (FAILED(result)) throw WindowsException(result);
        return processIdPointer.value;
      } finally {
        manager.detach();
        manager.release();
        free(manager.ptr);
      }
    });
  } finally {
    if (initializedHere) CoUninitialize();
  }
}

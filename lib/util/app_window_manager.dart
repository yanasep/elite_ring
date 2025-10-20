// import 'dart:ffi';
// import 'package:ffi/ffi.dart';
// import 'package:win32/win32.dart';

// class WindowsWindowManager {
//   static List<Map<String, dynamic>> getWindowsByExeName(String exeName) {
//     final results = <Map<String, dynamic>>[];
//     final processSnapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);

//     final processEntry = calloc<PROCESSENTRY32>();
//     processEntry.ref.dwSize = sizeOf<PROCESSENTRY32>();

//     if (Process32First(processSnapshot, processEntry) != 0) {
//       do {
//         final name = processEntry.ref.szExeFile.cast<Utf8>().toDartString();
//         if (name.toLowerCase() == exeName.toLowerCase()) {
//           final pid = processEntry.ref.th32ProcessID;
//           final windows = _enumWindowsForPid(pid);
//           results.addAll(windows);
//         }
//       } while (Process32Next(processSnapshot, processEntry) != 0);
//     }

//     CloseHandle(processSnapshot);
//     calloc.free(processEntry);

//     return results;
//   }

//   static List<Map<String, dynamic>> _enumWindowsForPid(int pid) {
//     final windows = <Map<String, dynamic>>[];

//     final callback = Pointer.fromFunction<EnumWindowsProc>(
//       (hwnd, lParam) {
//         final isVisible = IsWindowVisible(hwnd) != 0;
//         if (isVisible) {
//           final processIdPtr = calloc<Uint32>();
//           GetWindowThreadProcessId(hwnd, processIdPtr);
//           if (processIdPtr.value == pid) {
//             final buffer = calloc<Utf16>(256);
//             GetWindowText(hwnd, buffer, 256);
//             final title = buffer.toDartString();
//             windows.add({'hwnd': hwnd, 'title': title});
//             calloc.free(buffer);
//           }
//           calloc.free(processIdPtr);
//         }
//         return TRUE;
//       },
//       0,
//     );

//     EnumWindows(callback, 0);
//     return windows;
//   }

//   static void activateWindow(int hwnd) {
//     ShowWindow(hwnd, SW_SHOW);
//     SetForegroundWindow(hwnd);
//   }
// }

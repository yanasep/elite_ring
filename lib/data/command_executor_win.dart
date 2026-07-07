import 'dart:io';

import 'package:elite_ring/data/command_arg.dart';
import 'package:elite_ring/data/command_executor.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/platform/app_platform_services.dart';
import 'package:elite_ring/platform/window_candidate.dart';
import 'package:elite_ring/util/win_monitor_utility.dart';
import 'package:elite_ring/util/win_toast_utility.dart';
import 'package:elite_ring/util/win_utility.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

class CommandExecutorWindows implements CommandExecutor {
  final WindowSelectionHandler _selectWindows;

  CommandExecutorWindows({required WindowSelectionHandler selectWindows})
    : _selectWindows = selectWindows;

  @override
  Future<void> execute(Map<String, dynamic> args) async {
    try {
      final arg = CommandArg(args);
      arg.addProcessor(
        (x) => x.replaceAll(
          CommandArgKeyword.defaultBrowserExe,
          getDefaultBrowserExePath(),
        ),
      );
      arg.addProcessor(
        (x) => x.replaceAll(
          CommandArgKeyword.homeDir,
          Platform.environment['USERPROFILE'] ?? '',
        ),
      );

      final type = arg.get('type');
      switch (type) {
        case 'app':
          await _executeApp(arg);
          break;
        default:
          debugPrint('Unknown command type: $type');
          final message = type == null
              ? 'Action type not specified'
              : 'Invalid action type: $type';
          showToast('Action failed', message);
          break;
      }
    } catch (e) {
      debugPrint('Command execution failed.');
      debugPrint(e.toString());
    }
  }

  @override
  void focusApp(WindowCandidate window) {
    final hwnd = window.id as int;
    bringWindowToFront(hwnd);

    final mouseMonitorIndex = getMouseMonitorIndex();
    moveWindowToMonitor(hwnd, targetMonitorIndex: mouseMonitorIndex);
  }

  Future<void> _executeApp(CommandArg arg) async {
    if (!Platform.isWindows) throw Exception();

    final mouseMonitorIndex = getMouseMonitorIndex();

    final targetClass = arg.get('class');
    final targetExe = arg.get('exe');
    final excludeClasses = arg.getList('excludeClasses');
    final excludeExes = arg.getList('excludeExes');
    final hwnds = findWindowsByFilter((className, exePath) {
      if (targetClass != null && className != targetClass) return false;
      if (targetExe != null &&
          p.basename(exePath.toLowerCase()) !=
              p.basename(targetExe.toLowerCase())) {
        return false;
      }

      for (final excludeClass in excludeClasses) {
        if (className == excludeClass) return false;
      }
      for (final excludeExe in excludeExes) {
        if (p.basename(exePath.toLowerCase()) ==
            p.basename(excludeExe.toLowerCase())) {
          return false;
        }
      }

      return true;
    });

    bool forceShowSelector = arg.getAs<bool>('forceShowSelector') ?? false;
    if (hwnds.length == 1 && !forceShowSelector) {
      final hwnd = hwnds[0];
      bringWindowToFront(hwnd);
      moveWindowToMonitor(hwnd, targetMonitorIndex: mouseMonitorIndex);
    } else if (hwnds.isNotEmpty) {
      // Just show the selection UI. The rest is handled by the UI's callback.
      _selectWindow(hwnds);
    } else {
      // No existing window found, run a new process
      debugPrint("Window not found. Running a new process.");
      final runTarget = arg.get('run_target');
      if (runTarget != null) {
        final process = await Process.start(
          runTarget,
          [],
          // workingDirectory: p.dirname(runTarget),
          mode: ProcessStartMode.detached,
        );
        final hwnd = await waitForProcessHwnd(process.pid);
        if (hwnd != 0) {
          moveWindowToMonitor(hwnd, targetMonitorIndex: mouseMonitorIndex);
        }
      }
    }
  }

  void _selectWindow(List<int> hwnds) {
    _selectWindows([for (final hwnd in hwnds) WindowCandidate(id: hwnd)]);
  }

  /// 指定プロセスのwindowが取得できるまで待つ
  Future<int> waitForProcessHwnd(
    int pid, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    // ウィンドウ出現待機ループ
    final stopwatch = Stopwatch()..start();
    int hwnd = 0;

    while (stopwatch.elapsed < timeout) {
      hwnd = findWindowForPid(pid);
      if (hwnd != 0) break;
      await Future.delayed(const Duration(milliseconds: 200));
    }

    if (hwnd == 0) {
      debugPrint('wait window timeout');
      return 0;
    }

    debugPrint('Found window handle: 0x${hwnd.toRadixString(16)}');
    return hwnd;
  }
}

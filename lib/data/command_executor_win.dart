import 'dart:io';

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
  Future<void> execute(CommandConfig command) async {
    try {
      switch (command) {
        case AppCommandConfig():
          await _executeApp(_prepareCommand(command));
          break;
        case UnknownCommandConfig():
          debugPrint('Unknown command type: ${command.type}');
          final message = command.type.isEmpty
              ? 'Action type not specified'
              : 'Invalid action type: ${command.type}';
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

  AppCommandConfig _prepareCommand(AppCommandConfig command) {
    return command.replaceStrings((value) {
      return value
          .replaceAll(
            CommandArgKeyword.defaultBrowserExe,
            getDefaultBrowserExePath(),
          )
          .replaceAll(
            CommandArgKeyword.homeDir,
            Platform.environment['USERPROFILE'] ?? '',
          );
    });
  }

  Future<void> _executeApp(AppCommandConfig command) async {
    if (!Platform.isWindows) throw Exception();

    final mouseMonitorIndex = getMouseMonitorIndex();
    final hwnds = _findAppWindows(command);

    if (hwnds.length == 1 && !command.forceShowSelector) {
      final hwnd = hwnds[0];
      bringWindowToFront(hwnd);
      moveWindowToMonitor(hwnd, targetMonitorIndex: mouseMonitorIndex);
    } else if (hwnds.isNotEmpty) {
      // Just show the selection UI. The rest is handled by the UI's callback.
      _selectWindow(hwnds);
    } else {
      // No existing window found, run a new process
      debugPrint("Window not found. Running a new process.");
      final runTarget = command.runTarget;
      if (runTarget != null) {
        final process = await Process.start(
          runTarget,
          [],
          // workingDirectory: p.dirname(runTarget),
          mode: ProcessStartMode.detached,
        );
        final hwnd = await _waitForLaunchedWindow(process.pid, command);
        if (hwnd != 0) {
          moveWindowToMonitor(hwnd, targetMonitorIndex: mouseMonitorIndex);
        }
      }
    }
  }

  List<int> _findAppWindows(AppCommandConfig command) {
    return findWindowsByFilter((className, exePath) {
      return _matchesAppWindow(command, className, exePath);
    });
  }

  bool _matchesAppWindow(
    AppCommandConfig command,
    String className,
    String exePath,
  ) {
    final targetClass = command.targetClass;
    if (targetClass != null && className != targetClass) return false;

    final targetExe = command.targetExe;
    if (targetExe != null &&
        p.basename(exePath.toLowerCase()) !=
            p.basename(targetExe.toLowerCase())) {
      return false;
    }

    for (final excludeClass in command.excludeClasses) {
      if (className == excludeClass) return false;
    }
    for (final excludeExe in command.excludeExes) {
      if (p.basename(exePath.toLowerCase()) ==
          p.basename(excludeExe.toLowerCase())) {
        return false;
      }
    }

    return true;
  }

  void _selectWindow(List<int> hwnds) {
    _selectWindows([for (final hwnd in hwnds) WindowCandidate(id: hwnd)]);
  }

  Future<int> _waitForLaunchedWindow(
    int pid,
    AppCommandConfig command, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final stopwatch = Stopwatch()..start();

    while (stopwatch.elapsed < timeout) {
      if (_hasWindowMatchCriteria(command)) {
        final hwnds = _findAppWindows(command);
        if (hwnds.isNotEmpty) {
          final hwnd = hwnds.first;
          debugPrint(
            'Found launched window by app filter: 0x${hwnd.toRadixString(16)}',
          );
          return hwnd;
        }
      }

      final hwnd = findWindowForPid(pid);
      if (hwnd != 0) {
        debugPrint(
          'Found launched window by process id: 0x${hwnd.toRadixString(16)}',
        );
        return hwnd;
      }

      await Future.delayed(const Duration(milliseconds: 200));
    }

    debugPrint('wait window timeout');
    return 0;
  }

  bool _hasWindowMatchCriteria(AppCommandConfig command) {
    return command.targetClass != null || command.targetExe != null;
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

import 'dart:io';

import 'package:elite_ring/data/command_executor.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/platform/app_platform_services.dart';
import 'package:elite_ring/platform/window_candidate.dart';
import 'package:elite_ring/util/win_app_activation_utility.dart';
import 'package:elite_ring/util/win_monitor_utility.dart';
import 'package:elite_ring/util/win_toast_utility.dart';
import 'package:elite_ring/util/win_utility.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

class CommandExecutorWindows implements CommandExecutor {
  static const _launchFailureTitle = 'Application launch failed';
  static const _emptyLaunchTargetMessage = 'No launch target configured.';
  static const _applicationNotFoundMessage = 'Application not found.';
  static const _windowNotFoundMessage =
      'The application started, but its window could not be found.';
  static const _applicationStartFailedMessage =
      'The application could not be started.';
  static const _invalidLaunchTargetTypeMessage = 'Invalid launch target type.';

  final WindowSelectionHandler _selectWindows;

  final bool _moveToCursorMonitor;

  CommandExecutorWindows({
    required WindowSelectionHandler selectWindows,
    required bool moveToCursorMonitor,
  }) : _selectWindows = selectWindows,
       _moveToCursorMonitor = moveToCursorMonitor;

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

    _moveIfEnabled(hwnd, _targetMonitor);
  }

  int? get _targetMonitor =>
      _moveToCursorMonitor ? getMouseMonitorIndex() : null;

  void _moveIfEnabled(int hwnd, int? monitor) {
    if (monitor != null) {
      moveWindowToMonitor(hwnd, targetMonitorIndex: monitor);
    }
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

    // Capture the pointer position before waiting for a new window.
    final mouseMonitorIndex = _targetMonitor;
    final hwnds = _hasWindowMatchCriteria(command)
        ? _findAppWindows(command)
        : const <int>[];

    if (hwnds.length == 1 && !command.forceShowSelector) {
      final hwnd = hwnds[0];
      bringWindowToFront(hwnd);
      _moveIfEnabled(hwnd, mouseMonitorIndex);
    } else if (hwnds.isNotEmpty || command.forceShowSelector) {
      // Just show the selection UI. The rest is handled by the UI's callback.
      _selectWindow(hwnds);
    } else {
      // No existing window found, run a new process
      debugPrint("Window not found. Running a new process.");
      final runTarget = command.runTarget?.trim();
      final runTargetType = command.runTargetType;
      if (runTarget == null || runTarget.isEmpty) {
        await _showLaunchFailure(_emptyLaunchTargetMessage);
        return;
      }
      if (runTargetType == RunTargetType.invalid) {
        await _showLaunchFailure(_invalidLaunchTargetTypeMessage);
        return;
      }

      late final int processId;
      try {
        processId = await _startApplication(runTargetType, runTarget);
      } catch (error) {
        debugPrint('Failed to start application: $error');
        final message =
            error is ProcessException && _isApplicationNotFound(error)
            ? _applicationNotFoundMessage
            : _applicationStartFailedMessage;
        await _showLaunchFailure(message);
        return;
      }

      final hwnd = await _waitForLaunchedWindow(processId, command);
      if (hwnd == 0) {
        await _showLaunchFailure(_windowNotFoundMessage);
        return;
      }

      _moveIfEnabled(hwnd, mouseMonitorIndex);
    }
  }

  Future<int> _startApplication(
    RunTargetType? runTargetType,
    String runTarget,
  ) async {
    switch (runTargetType) {
      case null:
      case RunTargetType.exe:
      case RunTargetType.command:
        final process = await Process.start(
          runTarget,
          [],
          mode: ProcessStartMode.detached,
        );
        return process.pid;
      case RunTargetType.appId:
        return activateWindowsApplication(runTarget);
      case RunTargetType.invalid:
        throw StateError('Invalid launch target type.');
    }
  }

  Future<void> _showLaunchFailure(String message) {
    return showToast(_launchFailureTitle, message);
  }

  bool _isApplicationNotFound(ProcessException error) {
    const fileNotFoundError = 2;
    const pathNotFoundError = 3;
    return error.errorCode == fileNotFoundError ||
        error.errorCode == pathNotFoundError;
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
    if (targetClass != null &&
        _hasText(targetClass) &&
        className != targetClass) {
      return false;
    }

    final targetExe = command.targetExe;
    if (targetExe != null &&
        _hasText(targetExe) &&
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
    return _hasText(command.targetClass) ||
        _hasText(command.targetExe) ||
        command.excludeClasses.any(_hasText) ||
        command.excludeExes.any(_hasText);
  }

  bool _hasText(String? value) => value != null && value.trim().isNotEmpty;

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

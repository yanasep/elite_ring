import 'package:elite_ring/l10n/strings.dart';
import 'package:elite_ring/data/command_executor.dart';
import 'package:elite_ring/data/settings_repository.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:flutter/widgets.dart';
import 'package:elite_ring/platform/app_platform_services.dart';
import 'package:elite_ring/platform/current_platform_services.dart';
import 'package:elite_ring/platform/window_candidate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum WindowDisplayState { hidden, ring, grid, settings }

/// Keeps the settings window active independently of the ring hotkey.
final settingsVisibleProvider = NotifierProvider<IsShowNotifier, bool>(
  IsShowNotifier.new,
);

final windowDisplayStateProvider = Provider<WindowDisplayState>((ref) {
  if (ref.watch(settingsVisibleProvider)) return WindowDisplayState.settings;
  if (ref.watch(windowSelectorWindowsProvider) != null) {
    return WindowDisplayState.grid;
  }
  if (ref.watch(actionRingVisibleProvider)) {
    return WindowDisplayState.ring;
  }
  return WindowDisplayState.hidden;
});

class IntValueNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void updateIndex(int? index) => state = index;
}

final hoveredButtonIndexProvider = NotifierProvider<IntValueNotifier, int?>(
  IntValueNotifier.new,
);

final executedButtonIndexProvider = NotifierProvider<IntValueNotifier, int?>(
  IntValueNotifier.new,
);

class IsShowNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void updateValue(bool isShow) => state = isShow;
}

final isShowInputNotifierProvider = NotifierProvider<IsShowNotifier, bool>(
  IsShowNotifier.new,
);

// --- ActionRingの表示状態管理 ---
class ActionRingVisibleNotifier extends Notifier<bool> {
  @override
  bool build() {
    return false; // 初期状態は非表示
  }

  void show() {
    state = true;
  }

  void hide() {
    state = false;
  }
}

final actionRingVisibleProvider =
    NotifierProvider<ActionRingVisibleNotifier, bool>(
      ActionRingVisibleNotifier.new,
    );

// --- Window selector display state ---
class WindowSelectorWindowsNotifier extends Notifier<List<WindowCandidate>?> {
  @override
  List<WindowCandidate>? build() {
    return null;
  }

  void show(List<WindowCandidate> windows) {
    state = windows;
  }

  void hide() {
    state = null;
  }
}

final windowSelectorWindowsProvider =
    NotifierProvider<WindowSelectorWindowsNotifier, List<WindowCandidate>?>(
      WindowSelectorWindowsNotifier.new,
    );

class WindowSelectorDestinationNotifier extends Notifier<Object?> {
  @override
  Object? build() {
    return null;
  }

  void updateValue(Object destinationId) {
    state = destinationId;
  }
}

final windowSelectorDestinationProvider =
    NotifierProvider<WindowSelectorDestinationNotifier, Object?>(
      WindowSelectorDestinationNotifier.new,
    );

final appPlatformServicesProvider = Provider<AppPlatformServices>((ref) {
  return createAppPlatformServices();
});

/// Native menus and notifications resolve the current locale when displayed.
final nativeStringsProvider = Provider<AppLocalizations Function()>((ref) {
  return () {
    final language =
        ref.read(configRepositoryProvider).value?.language ??
        AppLanguage.system;
    return lookupAppLocalizations(
      displayLocale(
        language,
        WidgetsBinding.instance.platformDispatcher.locale,
      ),
    );
  };
});

// --- CommandExecutor ---
final commandExecutorProvider = Provider<CommandExecutor>((ref) {
  final platformServices = ref.watch(appPlatformServicesProvider);
  return platformServices.createCommandExecutor(
    strings: ref.watch(nativeStringsProvider),
    moveToCursorMonitor: ref.watch(
      configRepositoryProvider.select(
        (config) => config.value?.moveToCursorMonitor ?? true,
      ),
    ),
    selectWindows: (windows) {
      ref.read(windowSelectorWindowsProvider.notifier).show(windows);
    },
  );
});

// --- 派生Provider ---
final isUiVisibleProvider = Provider<bool>((ref) {
  if (ref.watch(settingsVisibleProvider)) return true;
  final isActionRingVisible = ref.watch(actionRingVisibleProvider);
  final isThumbnailGridVisible =
      ref.watch(windowSelectorWindowsProvider) != null;
  return isActionRingVisible || isThumbnailGridVisible;
});

class CanStartGridAnimationNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void updateValue(bool canStart) => state = canStart;
}

final canStartGridAnimationProvider =
    NotifierProvider<CanStartGridAnimationNotifier, bool>(
      CanStartGridAnimationNotifier.new,
    );

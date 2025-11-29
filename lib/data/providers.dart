import 'package:elite_ring/data/command_executor.dart';
import 'package:elite_ring/data/command_executor_win.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum WindowDisplayState { hidden, ring, grid }

final windowDisplayStateProvider = Provider<WindowDisplayState>((ref) {
  if (ref.watch(thumbnailGridHwndsProvider) != null) {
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

final hoveredButtonIndexProvider =
    NotifierProvider<IntValueNotifier, int?>(IntValueNotifier.new);

final executedButtonIndexProvider =
    NotifierProvider<IntValueNotifier, int?>(IntValueNotifier.new);


class IsShowNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void updateValue(bool isShow) => state = isShow;
}

final isShowInputNotifierProvider =
    NotifierProvider<IsShowNotifier, bool>(IsShowNotifier.new);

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
        ActionRingVisibleNotifier.new);


// --- ThumbnailGridの表示状態管理 ---
class ThumbnailGridHwndsNotifier extends Notifier<List<int>?> {
  @override
  List<int>? build() {
    return null; // 初期状態は非表示 (hwndsがnull)
  }

  void show(List<int> hwnds) {
    state = hwnds;
  }

  void hide() {
    state = null;
  }
}

final thumbnailGridHwndsProvider =
    NotifierProvider<ThumbnailGridHwndsNotifier, List<int>?>( 
        ThumbnailGridHwndsNotifier.new);

// --- CommandExecutor ---
final commandExecutorProvider = Provider<CommandExecutor>((ref) {
  return CommandExecutorWindows(ref);
});

// --- 派生Provider ---
final isUiVisibleProvider = Provider<bool>((ref) {
  final isActionRingVisible = ref.watch(actionRingVisibleProvider);
  final isThumbnailGridVisible = ref.watch(thumbnailGridHwndsProvider) != null;
  return isActionRingVisible || isThumbnailGridVisible;
});

class CanStartGridAnimationNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void updateValue(bool canStart) => state = canStart;
}

final canStartGridAnimationProvider =
    NotifierProvider<CanStartGridAnimationNotifier, bool>(
        CanStartGridAnimationNotifier.new);
import 'dart:async';
import 'dart:math';
import 'package:elite_ring/data/providers.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/presentation/action_button.dart';
import 'package:elite_ring/presentation/center_icon.dart';
import 'package:elite_ring/util/showing_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ActionRingViewModel {
  final RingConfig config;

  const ActionRingViewModel({required this.config});
}

class ActionRing extends ConsumerStatefulWidget {
  final ActionRingViewModel viewModel;

  const ActionRing({super.key, required this.viewModel});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return _ActionRingState();
  }
}

class _ActionRingState extends ConsumerState<ActionRing>
    with TickerProviderStateMixin {
  static const _showAnimationDuration = Duration(milliseconds: 100);
  static const _hideAnimationDuration = Duration(milliseconds: 150);
  static const _layerSwitchAnimationStart = 0.5;

  Offset _center = Offset.zero;
  late AnimationController _controller;
  late AnimationController _executionController;
  ShowingState _showingState = ShowingState.notInitialized;
  Timer? _cursorPollTimer;
  int _secondaryKeyState = 0;
  ModifierKey? _activeModifierKey;

  /// 直前までHoverしていたボタン。縮小アニメーション中に背面へ潜らないよう、
  /// Hover中のボタンの1つ手前に描画する。
  int? _previousHoveredIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 0),
    );
    _executionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    // ウィジェット中央を基準に
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        final box = context.findRenderObject() as RenderBox;
        _center = box.size.center(Offset.zero);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    var config = widget.viewModel.config;
    final actions = config.actionsForModifier(_activeModifierKey);
    ref.listen(isShowInputNotifierProvider, (_, isShow) {
      _onChangeShowHideInput(isShow);
    });
    ref.listen(hoveredButtonIndexProvider, (previous, _) {
      if (previous != null) _previousHoveredIndex = previous;
    });
    final paintOrder = _buttonPaintOrder(
      count: actions.length,
      frontIndex:
          ref.watch(executedButtonIndexProvider) ??
          ref.watch(hoveredButtonIndexProvider),
      secondIndex: _previousHoveredIndex,
    );

    var result = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final executionOpacity =
            1.0 -
            CurvedAnimation(
              parent: _executionController,
              curve: Curves.easeOut,
            ).value;
        final rotation = Tween<double>(
          begin: -pi / 4,
          end: 0,
        ).transform(opacity);

        return Opacity(
          opacity: opacity,
          child: Transform.rotate(
            angle: rotation,
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  // アクションボタン
                  // 並び替えてもStateがボタンに付いたままになるようkeyを指定
                  for (final i in paintOrder)
                    ActionButton(
                      key: ValueKey(i),
                      viewModel: ActionButtonViewModel(
                        index: i,
                        offset: _calcOffset(
                          config.radius * opacity,
                          i,
                          actions.length,
                        ),
                        iconCodeOrPath: actions[i].iconCodeOrPath,
                        isColorIcon: actions[i].isColorIcon,
                        size: config.iconSize,
                      ),
                    ),
                  Opacity(opacity: executionOpacity, child: CenterIcon()),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (_showingState == ShowingState.showAnim) {
      _controller.forward();
    }

    return result;
  }

  double get opacity {
    final showOpacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ).value;
    final executionOpacity =
        1.0 -
        CurvedAnimation(
          parent: _executionController,
          curve: Curves.easeOut,
        ).value;
    return showOpacity * executionOpacity;
  }

  @override
  void dispose() {
    _cursorPollTimer?.cancel();
    _executionController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onChangeShowHideInput(bool isShow) async {
    if (isShow) {
      if (_showingState == ShowingState.hidden ||
          _showingState == ShowingState.hideAnim ||
          _showingState == ShowingState.notInitialized) {
        _show();
      }
    } else {
      if (_showingState == ShowingState.shown) {
        final executed = await _executeSelected();
        _hide(executed: executed);
      } else if (_showingState == ShowingState.showAnim) {
        _hide(executed: false);
      }
    }
  }

  void _show() async {
    if (_showingState == ShowingState.shown ||
        _showingState == ShowingState.showAnim) {
      return;
    }

    _secondaryKeyState = ref
        .read(appPlatformServicesProvider)
        .getSecondaryActionButtonState();
    _updateActiveModifierKey(_readActiveModifierKey(), force: true);

    // Hide ThumbnailGrid if it's open
    ref.read(windowSelectorWindowsProvider.notifier).hide();

    // Notify that the ring should be visible
    ref.read(actionRingVisibleProvider.notifier).show();

    ref.read(executedButtonIndexProvider.notifier).updateIndex(null);
    ref.read(hoveredButtonIndexProvider.notifier).updateIndex(null);
    _controller.reset();
    _executionController.reset();

    _showingState = ShowingState.showAnim;

    _controller.duration = _showAnimationDuration;
    _controller.forward(from: 0);
    await Future.delayed(_controller.duration ?? Duration.zero);
    if (_showingState != ShowingState.showAnim) return;

    _showingState = ShowingState.shown;

    // XButtonをホールド中はマウスイベントが受け取れないため、手動でPollする
    _cursorPollTimer?.cancel();
    _cursorPollTimer = Timer.periodic(const Duration(milliseconds: 16), (
      timer,
    ) {
      _pollCursorPosition();
    });
  }

  Future<bool> _executeSelected() async {
    int? index = ref.read(hoveredButtonIndexProvider);
    final actions = widget.viewModel.config.actionsForModifier(
      _activeModifierKey,
    );
    if (index != null && index < actions.length) {
      ref.read(executedButtonIndexProvider.notifier).updateIndex(index);
      _executeCommand(actions[index]);
      return true;
    }
    return false;
  }

  void _hide({bool executed = false}) async {
    _cursorPollTimer?.cancel();
    _cursorPollTimer = null;
    if (_showingState == ShowingState.hidden ||
        _showingState == ShowingState.hideAnim) {
      return;
    }

    _showingState = ShowingState.hideAnim;
    bool isVisible = await ref
        .read(appPlatformServicesProvider)
        .isOverlayWindowVisible();
    if (_showingState != ShowingState.hideAnim) return;
    if (isVisible) {
      if (executed) {
        _executionController.forward(from: 0);
        await Future.delayed(_executionController.duration!);
        if (_showingState != ShowingState.hideAnim) return;
      } else {
        _controller.duration = _hideAnimationDuration;
        _controller.reverse();

        await Future.delayed(_controller.duration!);
        if (_showingState != ShowingState.hideAnim) return;
      }

      if (_showingState != ShowingState.hideAnim) return;
    }

    _controller.reset();
    _executionController.reset();
    ref.read(executedButtonIndexProvider.notifier).updateIndex(null);
    ref.read(hoveredButtonIndexProvider.notifier).updateIndex(null);
    _previousHoveredIndex = null;
    _showingState = ShowingState.hidden;
    _updateActiveModifierKey(null, force: true);
    ref.read(actionRingVisibleProvider.notifier).hide();
  }

  void _executeCommand(ActionConfig action) {
    final executor = ref.read(commandExecutorProvider);
    executor.execute(action.command);
  }

  void _pollCursorPosition() async {
    if (!mounted) return;
    if (_showingState != ShowingState.shown &&
        _showingState != ShowingState.showAnim) {
      return;
    }

    final prevSecondaryState = _secondaryKeyState;
    _secondaryKeyState = ref
        .read(appPlatformServicesProvider)
        .getSecondaryActionButtonState();
    final secondaryKeyPressed = _secondaryKeyState != prevSecondaryState;
    if (secondaryKeyPressed &&
        widget.viewModel.config.secondaryButtonCommand != null) {
      ref
          .read(commandExecutorProvider)
          .execute(widget.viewModel.config.secondaryButtonCommand!);
      return;
    }
    _syncActiveModifierKey();

    try {
      final localPosition = await ref
          .read(appPlatformServicesProvider)
          .getCursorPositionInOverlayWindow();

      final config = widget.viewModel.config;
      final actions = config.actionsForModifier(_activeModifierKey);
      final delta = localPosition - _center;
      int? index;

      if (delta.distanceSquared < config.innerRadius * config.innerRadius) {
        index = null;
      } else if (delta.distanceSquared >
          config.outerRadius * config.outerRadius) {
        index = null;
        _hide();
      } else if (actions.isEmpty) {
        index = null;
      } else {
        index = _calcIndexFromPos(actions.length, _center, localPosition);
      }

      if (ref.read(hoveredButtonIndexProvider) != index) {
        ref.read(hoveredButtonIndexProvider.notifier).updateIndex(index);
      }
    } catch (e) {
      // エラー処理（例: ウィンドウが閉じられた後など）
      _cursorPollTimer?.cancel();
    }
  }

  ModifierKey? _readActiveModifierKey() {
    return ref
        .read(appPlatformServicesProvider)
        .getActiveModifierKey(widget.viewModel.config.modifierKeys);
  }

  void _syncActiveModifierKey() {
    _updateActiveModifierKey(_readActiveModifierKey(), animate: true);
  }

  void _updateActiveModifierKey(
    ModifierKey? modifierKey, {
    bool force = false,
    bool animate = false,
  }) {
    if (!force && modifierKey == _activeModifierKey) return;

    if (mounted) {
      setState(() {
        _activeModifierKey = modifierKey;
      });
    } else {
      _activeModifierKey = modifierKey;
    }
    ref.read(hoveredButtonIndexProvider.notifier).updateIndex(null);
    ref.read(executedButtonIndexProvider.notifier).updateIndex(null);

    if (animate && _showingState == ShowingState.shown) {
      _playLayerSwitchAnimation();
    }
  }

  void _playLayerSwitchAnimation() {
    _controller.duration = _showAnimationDuration;
    _controller.forward(from: _layerSwitchAnimationStart);
  }

  Offset _calcOffset(double radius, int index, int count) {
    double angle = -pi / 2 + (2 * pi / count) * index;

    return Offset(cos(angle) * radius, sin(angle) * radius);
  }

  int? _calcIndexFromPos(int count, Offset center, Offset pos) {
    final delta = pos - center;

    if (delta == Offset.zero) {
      return null;
    }

    final angleStep = 2 * pi / count;

    var angle = atan2(delta.dy, delta.dx) + pi * 0.5;
    angle += angleStep / 2;

    if (angle < 0) {
      angle += 2 * pi;
    } else if (angle > 2 * pi) {
      angle -= 2 * pi;
    }

    return (angle / angleStep).floor();
  }
}

/// Stackに積むボタンのindex順を返す。後ろほど手前に描画される。
///
/// [frontIndex] を最前面、[secondIndex] をその1つ手前に置き、
/// 残りは元の順序を保つ。範囲外のindexは無視する。
List<int> _buttonPaintOrder({
  required int count,
  int? frontIndex,
  int? secondIndex,
}) {
  bool isValid(int? index) => index != null && index >= 0 && index < count;

  final front = isValid(frontIndex) ? frontIndex : null;
  final second = isValid(secondIndex) && secondIndex != front
      ? secondIndex
      : null;
  return [
    for (int i = 0; i < count; i++)
      if (i != front && i != second) i,
    ?second,
    ?front,
  ];
}

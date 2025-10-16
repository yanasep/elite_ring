import 'dart:math';
import 'package:elite_ring/data/command.dart';
import 'package:elite_ring/data/providers.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/presentation/action_button.dart';
import 'package:elite_ring/presentation/center_icon.dart';
import 'package:elite_ring/util/showing_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

class ActionRingViewModel {
  final RingConfig config;

  const ActionRingViewModel({
    required this.config
  });
}

class ActionRing extends ConsumerStatefulWidget {

  final ActionRingViewModel viewModel;

  const ActionRing({super.key,
    required this.viewModel
    });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return _ActionRingState();
  }
}

class _ActionRingState extends ConsumerState<ActionRing> 
  with SingleTickerProviderStateMixin, WindowListener {
  
  Offset _center = Offset.zero;
  late AnimationController _controller;
  ShowingState _showingState = ShowingState.notInitialized;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 0),
    );
    windowManager.addListener(this);
    
    // ウィジェット中央を基準に
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        final box = context.findRenderObject() as RenderBox;
        _center = box.size.center(Offset.zero);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    var config = widget.viewModel.config;
    ref.listen(isShowInputNotifierProvider, (_, isShow) {
      _onChangeShowHideInput(isShow);
    });
    // _onChangeShowHideInput(ref.read(isShowInputNotifierProvider));

    var result = MouseRegion(
      // behavior: HitTestBehavior.translucent,
      onHover: _onPointerMove,
      onExit: _onPointerExit,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final opacity = CurvedAnimation(
            parent: _controller,
            curve: Curves.easeOut,
          ).value;
          final rotation = Tween<double>(begin: -pi / 4, end: 0).transform(opacity);
          
          return Opacity(
            opacity: opacity,
            child: Transform.rotate(
              angle: rotation,
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CenterIcon(),
                    // // 中央アイコン
                    // Container(
                    //   width: 80,
                    //   height: 80,
                    //   decoration: BoxDecoration(
                    //     color: Colors.blueAccent.withAlpha(204),
                    //     shape: BoxShape.circle,
                    //     boxShadow: const [
                    //       BoxShadow(color: Colors.blueAccent, blurRadius: 20)
                    //     ],
                    //   ),
                    //   child: const Icon(Icons.blur_circular,
                    //       color: Colors.white, size: 40),
                    // ),
                    // アクションボタン
                    for (int i = 0; i < config.actions.length; i++)
                      ActionButton(
                        viewModel: ActionButtonViewModel(
                          index: i,
                          offset: _calcOffset(config.radius * opacity, i, config.actions.length),
                          iconCodeOrPath: config.actions[i].iconCodeOrPath,
                        )
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    // _controller.stop();
    _controller.forward();

    return result;
  }

  @override
  void dispose() {
    _controller.dispose();
    windowManager.removeListener(this);
    super.dispose();
  }

  void _onChangeShowHideInput(bool isShow) async {
    if (isShow) {
      if (_showingState == ShowingState.hidden || _showingState == ShowingState.hideAnim) {
        _show();
      }
    }
    else {
      if (_showingState == ShowingState.shown) {
        _executeSelected();
      }
      if (_showingState == ShowingState.shown || _showingState == ShowingState.showAnim) {
        _hide();
      }
    }
  }

  void _show() async {
    if (_showingState == ShowingState.shown || _showingState == ShowingState.showAnim) return;

    _showingState = ShowingState.showAnim;
    final mouse = await screenRetriever.getCursorScreenPoint();
    final windowSize = await windowManager.getSize();
    if (_showingState != ShowingState.showAnim) return;
    await windowManager.setPosition(
      Offset(mouse.dx - windowSize.width / 2, mouse.dy - windowSize.height / 2),
    );
    if (_showingState != ShowingState.showAnim) return;

    ref.read(hoveredButtonIndexProvider.notifier).updateIndex(null);

    await windowManager.show();
    if (_showingState != ShowingState.showAnim) return;
    await windowManager.focus();
    if (_showingState != ShowingState.showAnim) return;
    _controller.duration = Duration(milliseconds: 150);
    _controller.forward(from: 0);
    await Future.delayed(_controller.duration ?? Duration.zero);
    if (_showingState != ShowingState.showAnim) return;

    _showingState = ShowingState.shown;
  }

  void _executeSelected() async {
    int? index = ref.read(hoveredButtonIndexProvider);
    if (index != null) {
      _executeCommand(widget.viewModel.config.actions[index]);
    }
  }

  void _hide() async {
    if (_showingState == ShowingState.hidden || _showingState == ShowingState.hideAnim) return;
    
    _showingState = ShowingState.hideAnim;
    bool isVisible = await windowManager.isVisible();
    if (_showingState != ShowingState.hideAnim) return;
    if (isVisible) {
      _controller.duration = Duration(milliseconds: 250);
      _controller.reverse();
      
      await Future.delayed(_controller.duration ?? Duration.zero);
      if (_showingState != ShowingState.hideAnim) return;
      await windowManager.hide();
      if (_showingState != ShowingState.hideAnim) return;
    }
    
    ref.read(hoveredButtonIndexProvider.notifier).updateIndex(null);
    _showingState = ShowingState.hidden;
  }

  void _executeCommand(ActionConfig action) {
    CommandExecutor.execute(action.command, action.args);
  }
  
  void _onPointerMove(PointerEvent e) {
    if (_showingState != ShowingState.shown) return;

    final config = widget.viewModel.config;

    final delta = e.localPosition - _center;

    int? index;

    if (delta.distanceSquared < config.innerRadius * config.innerRadius) {
      index = null;
    }
    else if (delta.distanceSquared > config.outerRadius * config.outerRadius) {
      index = null;
    }
    else {
      index = _calcIndexFromPos(config.actions.length, _center, e.localPosition);
    }

    ref.read(hoveredButtonIndexProvider.notifier).updateIndex(index);
  }

  void _onPointerExit(PointerEvent e) {
    _hide();
  }
  
  Offset _calcOffset(double radius, int index, int count) {
    double angle = -pi / 2 + (2 * pi / count) * index;

    return Offset(
        cos(angle) * radius,
        sin(angle) * radius,
      );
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
      }
      else if (angle > 2 * pi) {
          angle -= 2 * pi;
      }

      return (angle / angleStep).floor();
  }
}

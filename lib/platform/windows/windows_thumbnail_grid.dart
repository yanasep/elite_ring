import 'dart:async';
import 'dart:ffi';
import 'package:elite_ring/l10n/strings.dart';
import 'package:elite_ring/platform/window_candidate.dart';
import 'package:elite_ring/util/win_thumbnail_utility.dart';
import 'package:elite_ring/util/win_utility.dart';
import 'package:flutter/material.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'package:win32/win32.dart';
import 'package:window_manager/window_manager.dart';

/// メイン：複数サムネイルをグリッド表示
class WindowsThumbnailGrid extends StatefulWidget {
  final List<WindowCandidate> windows;
  final void Function(WindowCandidate window) onSelect;
  final void Function()? onBackgroundTap;
  final int destinationHwnd; // Flutterウィンドウ自身のHWND
  final bool canStartAnimation; // 親からアニメーション開始を指示

  const WindowsThumbnailGrid({
    super.key,
    required this.windows,
    required this.onSelect,
    this.onBackgroundTap,
    required this.destinationHwnd,
    this.canStartAnimation = false,
  });

  @override
  State<WindowsThumbnailGrid> createState() => _WindowsThumbnailGridState();
}

class _WindowsThumbnailGridState extends State<WindowsThumbnailGrid>
    with WindowListener {
  late List<WindowCandidate> _windows;
  late final ScrollController _scrollController;
  late final List<GlobalKey<_ThumbnailCardState>> _cardKeys;
  bool _animationStarted = false;
  bool _backgroundTapHandled = false;
  bool _cardSelectionInProgress = false;
  bool _isWindowBlurListenerRegistered = false;
  Timer? _windowCheckTimer;

  @override
  void initState() {
    super.initState();
    _windows = List.from(widget.windows);
    _cardKeys = List.generate(
      _windows.length,
      (_) => GlobalKey<_ThumbnailCardState>(),
    );
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _updateWindowBlurListener();

    // Start periodic window existence check
    _windowCheckTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _checkWindowExistence();
    });

    if (widget.canStartAnimation) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _startCardAnimations(),
      );
    }
  }

  @override
  void didUpdateWidget(covariant WindowsThumbnailGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateWindowBlurListener();

    // canStartAnimationがfalseからtrueに変わった瞬間にアニメーションを開始
    if (widget.canStartAnimation && !oldWidget.canStartAnimation) {
      _startCardAnimations();
    }
  }

  void _startCardAnimations() {
    if (!mounted || _animationStarted) return;
    _animationStarted = true;

    final screenSize = MediaQuery.of(context).size;
    final screenCenter = Offset(screenSize.width / 2, screenSize.height / 2);

    for (final key in _cardKeys) {
      final cardState = key.currentState;
      final cardContext = key.currentContext;
      if (cardState == null || cardContext == null) continue;

      final renderBox = cardContext.findRenderObject() as RenderBox;
      final cardSize = renderBox.size;
      final cardPosition =
          renderBox.localToGlobal(Offset.zero) +
          Offset(0, 200); // 1列の場合に向きが被らないように少しずらす
      final cardCenter = Offset(
        cardPosition.dx + cardSize.width / 2,
        cardPosition.dy + cardSize.height / 2,
      );

      final vector = cardCenter - screenCenter;

      if (vector.distance == 0) {
        cardState.startAnimation(const Offset(0, 0.2));
        continue;
      }

      final normalized = vector / vector.distance;
      final beginOffset = normalized * 0.3;
      cardState.startAnimation(beginOffset);
    }
  }

  @override
  void dispose() {
    _windowCheckTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    if (_isWindowBlurListenerRegistered) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  @override
  void onWindowBlur() {
    if (!widget.canStartAnimation) return;
    _handleBackgroundTap();
  }

  void _updateWindowBlurListener() {
    if (widget.canStartAnimation == _isWindowBlurListenerRegistered) return;

    if (widget.canStartAnimation) {
      windowManager.addListener(this);
    } else {
      windowManager.removeListener(this);
    }
    _isWindowBlurListenerRegistered = widget.canStartAnimation;
  }

  void _handleBackgroundTap() {
    if (_backgroundTapHandled || _cardSelectionInProgress) return;
    _backgroundTapHandled = true;
    widget.onBackgroundTap?.call();
  }

  void _handleSelect(WindowCandidate window) {
    if (_backgroundTapHandled) return;
    _cardSelectionInProgress = true;
    widget.onSelect(window);
  }

  void _checkWindowExistence() {
    if (!mounted) return;

    final closedWindows = <WindowCandidate>[];
    for (final window in _windows) {
      final hwnd = _hwndOf(window);
      if (IsWindow(hwnd) == FALSE) {
        closedWindows.add(window);
      }
    }

    if (closedWindows.isNotEmpty) {
      setState(() {
        for (final window in closedWindows) {
          final index = _windows.indexOf(window);
          if (index != -1) {
            _windows.removeAt(index);
            _cardKeys.removeAt(index);
          }
        }
      });
    }
  }

  void _onScroll() {
    for (final key in _cardKeys) {
      key.currentState?.updateThumbnail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final windows = _windows;
    final itemHeight = 300;

    if (windows.isEmpty) {
      return GestureDetector(
        onTap: _handleBackgroundTap,
        child: Container(
          color: Colors.black.withAlpha(178),
          child: Center(
            child: Text(
              context.strings.noWindows,
              style: const TextStyle(fontSize: 18, color: Colors.white70),
            ),
          ),
        ),
      );
    }

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          _handleBackgroundTap();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: _handleBackgroundTap,
        child: Container(
          // Add Container here for background
          color: Colors.black.withAlpha(
            178,
          ), // Semi-transparent black background
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(8),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    // Subtract vertical padding to be precise
                    minHeight: constraints.maxHeight - 16,
                  ),
                  child: Center(
                    child: Wrap(
                      spacing: 32,
                      runSpacing: 32,
                      alignment: WrapAlignment.center,
                      children: List.generate(windows.length, (i) {
                        final window = windows[i];
                        final hwnd = _hwndOf(window);
                        return ThumbnailCard(
                          key: _cardKeys[i],
                          hwnd: hwnd,
                          destinationHwnd: widget.destinationHwnd,
                          onSelect: (_) => _handleSelect(window),
                          onClose: (closedHwnd) async {
                            closeWindow(closedHwnd);
                            // Wait for window to close
                            await Future.delayed(
                              const Duration(milliseconds: 200),
                            );
                            // Check if window is actually closed
                            if (IsWindow(closedHwnd) == FALSE) {
                              if (mounted) {
                                setState(() {
                                  final index = _windows.indexOf(window);
                                  if (index != -1) {
                                    _windows.removeAt(index);
                                    _cardKeys.removeAt(index);
                                  }
                                });
                              }
                            }
                          },
                          height: itemHeight.toDouble(),
                        );
                      }),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  int _hwndOf(WindowCandidate window) => window.id as int;
}

/// 個々のサムネイルカード
class ThumbnailCard extends StatefulWidget {
  final int hwnd;
  final int destinationHwnd;
  final void Function(int hwnd) onSelect;
  final void Function(int hwnd) onClose;
  final double height;

  const ThumbnailCard({
    super.key,
    required this.hwnd,
    required this.destinationHwnd,
    required this.onSelect,
    required this.onClose,
    required this.height,
  });

  @override
  State<ThumbnailCard> createState() => _ThumbnailCardState();
}

class _ThumbnailCardState extends State<ThumbnailCard>
    with SingleTickerProviderStateMixin {
  late final _NativeThumbnailHost _nativeHost;
  late final Pointer<RECT> _rec;
  late final double _thumbnailWidth;
  final key = GlobalKey();
  bool _isCallbackScheduled = false;
  bool _isHovered = false;

  late final AnimationController _animationController;
  Animation<Offset>? _slideAnimation;

  @override
  void initState() {
    super.initState();
    _nativeHost = _NativeThumbnailHost(
      destinationHwnd: widget.destinationHwnd,
      sourceHwnd: widget.hwnd,
    );
    _nativeHost.register();
    _thumbnailWidth = _calculateThumbnailWidth();
    _rec = calloc<RECT>();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    );

    _animationController.addListener(() {
      if (mounted) {
        updateThumbnail();
      }
    });

    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) updateThumbnail();
        });
      }
    });
  }

  void startAnimation(Offset begin) {
    if (!mounted) return;
    setState(() {
      _slideAnimation = Tween<Offset>(begin: begin, end: Offset.zero).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
      );
    });
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nativeHost.unregister();
    calloc.free(_rec);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = getWindowTitle(widget.hwnd);

    if (_slideAnimation == null) {
      // アニメーションが準備できるまで、同じサイズの透明なボックスを表示してレイアウトを維持
      return SizedBox(width: _thumbnailWidth, height: widget.height + 38);
    }

    return SlideTransition(
      position: _slideAnimation!,
      child: GestureDetector(
        onTap: () => widget.onSelect(widget.hwnd),
        child: MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: SizedBox(
            width: _thumbnailWidth,
            child: Column(
              children: [
                Container(
                  height: 38,
                  padding: const EdgeInsets.only(left: 16),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(
                      60,
                      32,
                      32,
                      32,
                    ).withAlpha(_isHovered ? 255 : 130),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(10),
                      topRight: Radius.circular(10),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            inherit: false,
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.white70,
                        ),
                        onPressed: () => widget.onClose(widget.hwnd),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          hoverColor: Colors.redAccent,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.only(
                              topRight: Radius.circular(10),
                            ),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        splashRadius: 16,
                      ),
                    ],
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (!_isCallbackScheduled) {
                      _isCallbackScheduled = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        updateThumbnail();
                        _isCallbackScheduled = false;
                      });
                    }

                    return Container(
                      key: key,
                      height: widget.height,
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(40),
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(10),
                          bottomRight: Radius.circular(10),
                        ),
                        border: Border.all(color: Colors.white24),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void updateThumbnail() {
    if (!mounted || key.currentContext == null) return;

    final context = key.currentContext!;
    final renderBox = context.findRenderObject() as RenderBox;
    if (!renderBox.hasSize || !renderBox.attached) return;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;

    final rect = _rec.ref
      ..left = (position.dx * devicePixelRatio).toInt()
      ..top = (position.dy * devicePixelRatio).toInt()
      ..right = ((position.dx + size.width) * devicePixelRatio).toInt()
      ..bottom = ((position.dy + size.height) * devicePixelRatio).toInt();

    _nativeHost.updateDestination(rect);
  }

  double _calculateThumbnailWidth() {
    final sourceSize = _nativeHost.querySourceSize() ?? _queryWindowRectSize();
    if (sourceSize == null || sourceSize.height <= 0) {
      return widget.height;
    }

    return widget.height * sourceSize.width / sourceSize.height;
  }

  ({int width, int height})? _queryWindowRectSize() {
    final sourceRect = getWinRect(widget.hwnd);
    if (sourceRect.width <= 0 || sourceRect.height <= 0) {
      return null;
    }

    return (width: sourceRect.width, height: sourceRect.height);
  }
}

/// Win32のDWMサムネイル制御クラス
class _NativeThumbnailHost {
  final int destinationHwnd;
  final int sourceHwnd;

  int _thumbHandle = 0;
  bool _registered = false;
  int _opacity = 255;

  _NativeThumbnailHost({
    required this.destinationHwnd,
    required this.sourceHwnd,
  });

  void register() {
    if (_registered) return;

    final ph = calloc<UintPtr>();
    final hr = DwmRegisterThumbnail(destinationHwnd, sourceHwnd, ph);
    if (hr != S_OK) {
      calloc.free(ph);
      debugPrint("DwmRegisterThumbnail failed: $hr");
      return;
    }
    _thumbHandle = ph.value;
    calloc.free(ph);
    _registered = true;
  }

  void updateDestination(RECT rect) {
    if (!_registered) return;

    final props = calloc<DWM_THUMBNAIL_PROPERTIES>();
    props.ref.dwFlags =
        DWM_TNP_RECTDESTINATION | DWM_TNP_VISIBLE | DWM_TNP_OPACITY;
    props.ref.fVisible = TRUE;
    props.ref.opacity = _opacity;
    props.ref.rcDestination = rect;

    final hr = DwmUpdateThumbnailProperties(_thumbHandle, props);
    if (hr != S_OK) {
      debugPrint("DwmUpdateThumbnailProperties failed: $hr");
    }
    calloc.free(props);
  }

  ({int width, int height})? querySourceSize() {
    if (!_registered) return null;

    final sourceSize = calloc<DWM_SIZE>();
    final hr = DwmQueryThumbnailSourceSize(_thumbHandle, sourceSize);
    if (hr != S_OK) {
      calloc.free(sourceSize);
      debugPrint("DwmQueryThumbnailSourceSize failed: $hr");
      return null;
    }

    final result = (width: sourceSize.ref.cx, height: sourceSize.ref.cy);
    calloc.free(sourceSize);

    if (result.width <= 0 || result.height <= 0) {
      return null;
    }

    return result;
  }

  void setOpacity(int opacity) {
    _opacity = opacity.clamp(0, 255);
    if (!_registered) return;
    final props = calloc<DWM_THUMBNAIL_PROPERTIES>();
    props.ref.dwFlags = DWM_TNP_OPACITY;
    props.ref.opacity = _opacity;
    DwmUpdateThumbnailProperties(_thumbHandle, props);
    calloc.free(props);
  }

  void unregister() {
    if (!_registered) return;
    DwmUnregisterThumbnail(_thumbHandle);
    _thumbHandle = 0;
    _registered = false;
  }
}

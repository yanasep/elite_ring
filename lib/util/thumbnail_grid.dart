import 'dart:ffi';
import 'package:elite_ring/util/win_thumbnail_utility.dart';
import 'package:elite_ring/util/win_utility.dart';
import 'package:flutter/material.dart';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// メイン：複数サムネイルをグリッド表示
class ThumbnailGrid extends StatefulWidget {
  final List<int> hwndList;
  final void Function(int hwnd) onSelect;
  final int destinationHwnd; // Flutterウィンドウ自身のHWND

  const ThumbnailGrid({
    super.key,
    required this.hwndList,
    required this.onSelect,
    required this.destinationHwnd,
  });

  @override
  State<ThumbnailGrid> createState() => _ThumbnailGridState();
}

class _ThumbnailGridState extends State<ThumbnailGrid> {
  @override
  Widget build(BuildContext context) {
    final hwnds = widget.hwndList;
    final itemHeight = 300;

    if (hwnds.isEmpty) {
      return const Center(
        child: Text('No Windows Detected',
            style: TextStyle(fontSize: 18, color: Colors.white70)),
      );
    }

    return SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: List.generate(hwnds.length, (i) {
                final hwnd = hwnds[i];
                final sourceRect = getWinRect(hwnd);
                final scale = itemHeight / sourceRect.height;
                return ThumbnailCard(
                  hwnd: hwnd,
                  destinationHwnd: widget.destinationHwnd,
                  onSelect: widget.onSelect,
                  width: sourceRect.width * scale,
                  height: itemHeight.toDouble(),
                );
              }),
            );
          },
        ),
    );
  }
}

/// 個々のサムネイルカード
class ThumbnailCard extends StatefulWidget {
  final int hwnd;
  final int destinationHwnd;
  final void Function(int hwnd) onSelect;
  final double width;
  final double height;

  const ThumbnailCard({
    super.key,
    required this.hwnd,
    required this.destinationHwnd,
    required this.onSelect,
    required this.width,
    required this.height
  });

  @override
  State<ThumbnailCard> createState() => _ThumbnailCardState();
}

class _ThumbnailCardState extends State<ThumbnailCard> {
  late final _NativeThumbnailHost _nativeHost;
  late final Pointer<RECT> _rectPtr;
  final key = GlobalKey();
  bool _isCallbackScheduled = false;

  @override
  void initState() {
    super.initState();
    _nativeHost = _NativeThumbnailHost(
      destinationHwnd: widget.destinationHwnd,
      sourceHwnd: widget.hwnd,
    );
    _nativeHost.register();

    _rectPtr = calloc<RECT>();
  }

  @override
  void dispose() {
    _nativeHost.unregister();
    calloc.free(_rectPtr);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => widget.onSelect(widget.hwnd),
      child: MouseRegion(
        onEnter: (_) => _nativeHost.setOpacity(255),
        onExit: (_) => _nativeHost.setOpacity(180),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (!_isCallbackScheduled) {
              _isCallbackScheduled = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _updateThumbnailPosition();
                _isCallbackScheduled = false;
              });
            }

            return Container(
              key: key,
              width: widget.width,
              height: widget.height,
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(40),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white24),
              ),
            );
          },
        ),
      ),
    );
  }

  void _updateThumbnailPosition() {
    if (!mounted || key.currentContext == null) return;

    final context = key.currentContext!;
    final renderBox = context.findRenderObject() as RenderBox;
    if (!renderBox.hasSize || !renderBox.attached) return;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;

    final rect = _rectPtr.ref
      ..left = (position.dx * devicePixelRatio).toInt()
      ..top = (position.dy * devicePixelRatio).toInt()
      ..right = ((position.dx + size.width) * devicePixelRatio).toInt()
      ..bottom = ((position.dy + size.height) * devicePixelRatio).toInt();

    _nativeHost.updateDestination(rect);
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

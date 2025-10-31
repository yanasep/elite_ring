// import 'dart:ffi';
// import 'package:flutter/material.dart';
// import 'package:ffi/ffi.dart';
// import 'package:win32/win32.dart';

// /// メイン：複数サムネイルをグリッド表示
// class ThumbnailGrid extends StatefulWidget {
//   final List<int> hwndList;
//   final void Function(int hwnd) onSelect;
//   final int destinationHwnd; // Flutterウィンドウ自身のHWND

//   const ThumbnailGrid({
//     super.key,
//     required this.hwndList,
//     required this.onSelect,
//     required this.destinationHwnd,
//   });

//   @override
//   State<ThumbnailGrid> createState() => _ThumbnailGridState();
// }

// class _ThumbnailGridState extends State<ThumbnailGrid> {
//   @override
//   Widget build(BuildContext context) {
//     final hwnds = widget.hwndList;

//     if (hwnds.isEmpty) {
//       return const Center(
//         child: Text('No Windows Detected',
//             style: TextStyle(fontSize: 18, color: Colors.white70)),
//       );
//     }

//     return GridView.builder(
//       padding: const EdgeInsets.all(24),
//       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//         crossAxisCount: 3,
//         crossAxisSpacing: 24,
//         mainAxisSpacing: 24,
//         childAspectRatio: 16 / 9,
//       ),
//       itemCount: hwnds.length,
//       itemBuilder: (context, i) {
//         final hwnd = hwnds[i];
//         return _ThumbnailCard(
//           hwnd: hwnd,
//           destinationHwnd: widget.destinationHwnd,
//           onSelect: widget.onSelect,
//         );
//       },
//     );
//   }
// }

// /// 個々のサムネイルカード
// class _ThumbnailCard extends StatefulWidget {
//   final int hwnd;
//   final int destinationHwnd;
//   final void Function(int hwnd) onSelect;

//   const _ThumbnailCard({
//     required this.hwnd,
//     required this.destinationHwnd,
//     required this.onSelect,
//   });

//   @override
//   State<_ThumbnailCard> createState() => _ThumbnailCardState();
// }

// class _ThumbnailCardState extends State<_ThumbnailCard> {
//   late final _NativeThumbnailHost _nativeHost;

//   @override
//   void initState() {
//     super.initState();
//     _nativeHost = _NativeThumbnailHost(
//       destinationHwnd: widget.destinationHwnd,
//       sourceHwnd: widget.hwnd,
//     );
//     _nativeHost.register();
//   }

//   @override
//   void dispose() {
//     _nativeHost.unregister();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: () => widget.onSelect(widget.hwnd),
//       child: MouseRegion(
//         onEnter: (_) => _nativeHost.setOpacity(255),
//         onExit: (_) => _nativeHost.setOpacity(180),
//         child: LayoutBuilder(
//           builder: (context, constraints) {
//             final rect = RECT()
//               ..left = constraints.biggest.width * 0.1 ~/ 1
//               ..top = constraints.biggest.height * 0.1 ~/ 1
//               ..right = constraints.biggest.width.toInt() - 2
//               ..bottom = constraints.biggest.height.toInt() - 2;

//             WidgetsBinding.instance.addPostFrameCallback((_) {
//               _nativeHost.updateDestination(rect);
//             });

//             return Container(
//               decoration: BoxDecoration(
//                 color: Colors.black.withOpacity(0.15),
//                 borderRadius: BorderRadius.circular(10),
//                 border: Border.all(color: Colors.white24),
//               ),
//               child: const Center(
//                 child: Text(
//                   "Live Preview",
//                   style: TextStyle(color: Colors.white70, fontSize: 12),
//                 ),
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }
// }

// /// Win32のDWMサムネイル制御クラス
// class _NativeThumbnailHost {
//   final int destinationHwnd;
//   final int sourceHwnd;

//   int _thumbHandle = 0;
//   bool _registered = false;
//   int _opacity = 255;

//   _NativeThumbnailHost({
//     required this.destinationHwnd,
//     required this.sourceHwnd,
//   });

//   void register() {
//     if (_registered) return;

//     final ph = calloc<UintPtr>();
//     final hr = DwmRegisterThumbnail(destinationHwnd, sourceHwnd, ph);
//     if (hr != S_OK) {
//       calloc.free(ph);
//       debugPrint("DwmRegisterThumbnail failed: $hr");
//       return;
//     }
//     _thumbHandle = ph.value;
//     calloc.free(ph);
//     _registered = true;
//   }

//   void updateDestination(RECT rect) {
//     if (!_registered) return;

//     final props = calloc<DWM_THUMBNAIL_PROPERTIES>();
//     props.ref.dwFlags =
//         DWM_TNP_RECTDESTINATION | DWM_TNP_VISIBLE | DWM_TNP_OPACITY;
//     props.ref.fVisible = TRUE;
//     props.ref.opacity = _opacity;
//     props.ref.rcDestination = rect;

//     final hr = DwmUpdateThumbnailProperties(_thumbHandle, props);
//     if (hr != S_OK) {
//       debugPrint("DwmUpdateThumbnailProperties failed: $hr");
//     }
//     calloc.free(props);
//   }

//   void setOpacity(int opacity) {
//     _opacity = opacity.clamp(0, 255);
//     if (!_registered) return;
//     final props = calloc<DWM_THUMBNAIL_PROPERTIES>();
//     props.ref.dwFlags = DWM_TNP_OPACITY;
//     props.ref.opacity = _opacity;
//     DwmUpdateThumbnailProperties(_thumbHandle, props);
//     calloc.free(props);
//   }

//   void unregister() {
//     if (!_registered) return;
//     DwmUnregisterThumbnail(_thumbHandle);
//     _thumbHandle = 0;
//     _registered = false;
//   }
// }

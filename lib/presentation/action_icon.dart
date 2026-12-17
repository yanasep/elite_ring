import 'dart:io';

import 'package:flutter/material.dart';

/// The same Material glyph or tinted image in the launcher and its editor.
class ActionIcon extends StatelessWidget {
  /// Accepts a decimal Material icon code or an image file path.
  const ActionIcon({
    super.key,
    required this.source,
    required this.size,
    required this.keepColor,
  });

  /// Icon code or file path from the action.
  final String source;

  /// Glyph size without the circular button background.
  final double size;

  /// Shows the original image colors when enabled.
  final bool keepColor;

  @override
  Widget build(BuildContext context) {
    final code = int.tryParse(source);
    final fallback = Icon(
      Icons.broken_image_outlined,
      size: size,
      color: Colors.white,
    );
    if (source.isEmpty) return fallback;
    if (code != null) {
      if (code <= 0 || code > 0x10ffff || (code >= 0xd800 && code <= 0xdfff)) {
        return fallback;
      }
      return Icon(
        // ignore: non_const_argument_for_const_parameter
        IconData(code, fontFamily: 'MaterialIcons'),
        color: Colors.white,
        size: size,
      );
    }
    return Center(
      child: Image.file(
        File(source),
        width: size,
        height: size,
        color: keepColor ? null : Colors.white,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

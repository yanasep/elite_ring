import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

// アニメーション情報構造体
final class ANIMATIONINFO extends Struct {
  @Uint32()
  external int cbSize;

  @Int32()
  external int iMinAnimate;
}

bool isWindowAnimationEnabled() {
  final info = calloc<ANIMATIONINFO>();
  info.ref.cbSize = sizeOf<ANIMATIONINFO>();

  // 現在の設定を取得
  SystemParametersInfo(
    SPI_GETANIMATION,
    info.ref.cbSize,
    info.cast(),
    0,
  );

  bool enabled = info.ref.iMinAnimate != 0;

  calloc.free(info);

  return enabled;
}

void setWindowAnimationEnabled(bool enabled) {
  final info = calloc<ANIMATIONINFO>();
  info.ref.cbSize = sizeOf<ANIMATIONINFO>();

  // 現在の設定を取得
  SystemParametersInfo(
    SPI_GETANIMATION,
    info.ref.cbSize,
    info.cast(),
    0,
  );

  // アニメーション有効/無効を設定
  info.ref.iMinAnimate = enabled ? 1 : 0;

  SystemParametersInfo(
    SPI_SETANIMATION,
    info.ref.cbSize,
    info.cast(),
    SPIF_SENDCHANGE,
  );

  calloc.free(info);
}

void overrideAnimationScope(bool enable, void Function() action) {
  bool prevEnable = isWindowAnimationEnabled();

  if (enable != prevEnable) setWindowAnimationEnabled(enable);

  try {
    // ユーザーの処理を実行
    action();
  } finally {
    if (enable != prevEnable) setWindowAnimationEnabled(prevEnable);
  }
}
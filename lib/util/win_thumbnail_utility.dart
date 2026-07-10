// ignore_for_file: non_constant_identifier_names, camel_case_types, constant_identifier_names

import 'dart:ffi';
import 'package:win32/win32.dart';

/// DWM API のバインディングを自前定義
final _dwmapi = DynamicLibrary.open('dwmapi.dll');

final DwmRegisterThumbnail = _dwmapi
    .lookupFunction<
      Int32 Function(
        IntPtr hwndDestination,
        IntPtr hwndSource,
        Pointer<UintPtr> phThumbnailId,
      ),
      int Function(
        int hwndDestination,
        int hwndSource,
        Pointer<UintPtr> phThumbnailId,
      )
    >('DwmRegisterThumbnail');

final DwmUpdateThumbnailProperties = _dwmapi
    .lookupFunction<
      Int32 Function(
        IntPtr hThumbnailId,
        Pointer<DWM_THUMBNAIL_PROPERTIES> ptnProperties,
      ),
      int Function(
        int hThumbnailId,
        Pointer<DWM_THUMBNAIL_PROPERTIES> ptnProperties,
      )
    >('DwmUpdateThumbnailProperties');

final DwmUnregisterThumbnail = _dwmapi
    .lookupFunction<
      Int32 Function(IntPtr hThumbnailId),
      int Function(int hThumbnailId)
    >('DwmUnregisterThumbnail');

final DwmQueryThumbnailSourceSize = _dwmapi
    .lookupFunction<
      Int32 Function(IntPtr hThumbnailId, Pointer<DWM_SIZE> pSize),
      int Function(int hThumbnailId, Pointer<DWM_SIZE> pSize)
    >('DwmQueryThumbnailSourceSize');

final class DWM_SIZE extends Struct {
  @Int32()
  external int cx;

  @Int32()
  external int cy;
}

/// DWM_THUMBNAIL_PROPERTIES 構造体定義
final class DWM_THUMBNAIL_PROPERTIES extends Struct {
  @Uint32()
  external int dwFlags;

  external RECT rcDestination;
  external RECT rcSource;

  @Uint8()
  external int opacity;

  @Int32()
  external int fVisible;

  @Int32()
  external int fSourceClientAreaOnly;
}

// DWM_THUMBNAIL_PROPERTIES.dwFlags 用フラグ定数
const int DWM_TNP_RECTDESTINATION = 0x00000001;
const int DWM_TNP_RECTSOURCE = 0x00000002;
const int DWM_TNP_OPACITY = 0x00000004;
const int DWM_TNP_VISIBLE = 0x00000008;
const int DWM_TNP_SOURCECLIENTAREAONLY = 0x00000010;

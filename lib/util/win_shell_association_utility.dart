import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

typedef _AssocQueryStringNative =
    Int32 Function(
      Uint32 flags,
      Uint32 stringType,
      Pointer<Utf16> association,
      Pointer<Utf16> extra,
      Pointer<Utf16> output,
      Pointer<Uint32> outputLength,
    );

typedef _AssocQueryStringDart =
    int Function(
      int flags,
      int stringType,
      Pointer<Utf16> association,
      Pointer<Utf16> extra,
      Pointer<Utf16> output,
      Pointer<Uint32> outputLength,
    );

const _assocStringExecutable = 2;

final _assocQueryString = DynamicLibrary.open('shlwapi.dll')
    .lookupFunction<_AssocQueryStringNative, _AssocQueryStringDart>(
      'AssocQueryStringW',
    );

/// Returns the executable registered for a Windows protocol association.
String queryAssociatedExecutable(String protocol) {
  return using((arena) {
    final association = protocol.toNativeUtf16(allocator: arena);
    final outputLength = arena<Uint32>();

    final sizeResult = _assocQueryString(
      0,
      _assocStringExecutable,
      association,
      nullptr.cast(),
      nullptr.cast(),
      outputLength,
    );
    if (FAILED(sizeResult)) throw WindowsException(sizeResult);

    if (outputLength.value == 0) {
      throw StateError('No executable is associated with $protocol.');
    }

    final output = arena<Uint16>(outputLength.value).cast<Utf16>();
    final result = _assocQueryString(
      0,
      _assocStringExecutable,
      association,
      nullptr.cast(),
      output,
      outputLength,
    );
    if (FAILED(result)) throw WindowsException(result);

    return output.toDartString();
  });
}

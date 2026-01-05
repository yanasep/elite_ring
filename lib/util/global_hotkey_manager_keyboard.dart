import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

enum ComboEventType { down } // RegisterHotKey only supports Down

typedef ComboCallback = void Function(ComboEventType event);

final globalHotKeyManagerKeyboard = GlobalHotKeyManagerKeyboard();

/// RegisterHotKeyを使用したキーボード専用のホットキー管理。
/// 非常に軽量で、OSレベルで他のアプリへの入力を抑制（Swallow）できます。
/// ただし、OSの仕様上、キーの「離上(Up)」イベントの検知は困難です。
class GlobalHotKeyManagerKeyboard {
  static final GlobalHotKeyManagerKeyboard _instance =
      GlobalHotKeyManagerKeyboard._();
  factory GlobalHotKeyManagerKeyboard() => _instance;
  GlobalHotKeyManagerKeyboard._();

  final Map<int, ComboCallback> _idToCallback = {};
  int _hwnd = 0;
  bool _initialized = false;

  void _init() {
    if (_initialized) return;
    _initialized = true;

    // メッセージ受信用の非表示ウィンドウを作成
    final className = 'HotkeyMessageWindow'.toNativeUtf16();
    final wc = calloc<WNDCLASS>()
      ..ref.lpfnWndProc = NativeCallable<WNDPROC>.isolateLocal(
        _windowProc,
        exceptionalReturn: 0,
      ).nativeFunction
      ..ref.lpszClassName = className.cast();
    RegisterClass(wc);

    _hwnd = CreateWindowEx(
      0,
      className.cast(),
      nullptr,
      0,
      0,
      0,
      0,
      0,
      HWND_MESSAGE, // Message-only window
      0,
      0,
      nullptr,
    );
  }

  /// 登録: vkCodes の最初の要素をメインキー、残りを修飾キー（MOD_CONTROL等）として扱います。
  /// (簡易的な参考用実装のため、vkCodes[0]のみをキーとして登録します)
  void registerHotKey(int vkCode, int fsModifiers, ComboCallback callback) {
    _init();
    final id = _idToCallback.length + 1;
    if (RegisterHotKey(_hwnd, id, fsModifiers, vkCode) != 0) {
      _idToCallback[id] = callback;
    }
  }

  void unregisterAll() {
    for (final id in _idToCallback.keys) {
      UnregisterHotKey(_hwnd, id);
    }
    _idToCallback.clear();
  }

  void dispose() {
    unregisterAll();
    if (_hwnd != 0) DestroyWindow(_hwnd);
  }

  // Internal access for top-level WindowProc
  Map<int, ComboCallback> get callbacks => _idToCallback;
}

int _windowProc(int hwnd, int msg, int wParam, int lParam) {
  if (msg == WM_HOTKEY) {
    final id = wParam;
    final callback = globalHotKeyManagerKeyboard.callbacks[id];
    callback?.call(ComboEventType.down);
    return 0;
  }
  return DefWindowProc(hwnd, msg, wParam, lParam);
}

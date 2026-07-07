import 'dart:async';
import 'package:win32/win32.dart';

enum ComboEventType { down, up }

typedef ComboCallback = void Function(ComboEventType event);

final globalHotKeyManagerPolling = GlobalHotKeyManagerPolling();

// Polling方式でのホットキー検知。
// 動作が軽いが、ホットキーの消化(他アプリに送信されないようにする)ができない。
class GlobalHotKeyManagerPolling {
  static final GlobalHotKeyManagerPolling _instance =
      GlobalHotKeyManagerPolling._();
  factory GlobalHotKeyManagerPolling() => _instance;
  GlobalHotKeyManagerPolling._();

  final List<_ComboEntry> _combos = [];
  final Map<int, bool> _keyStates = {};
  Timer? _pollTimer;
  bool _isRunning = false;

  /// 登録: 例 -> [VK_CONTROL, VK_MENU, 0x48] (Ctrl+Alt+H)
  void registerHotKey(List<int> vkCodes, ComboCallback callback) {
    _combos.add(_ComboEntry(vkCodes, callback));
    for (final vk in vkCodes) {
      _keyStates.putIfAbsent(vk, () => false);
    }
    _startPollingIfNeeded();
  }

  void unregisterAll() {
    _combos.clear();
    _keyStates.clear();
    _stopPolling();
  }

  void _startPollingIfNeeded() {
    if (_isRunning) return;
    _isRunning = true;

    _pollTimer = Timer.periodic(const Duration(milliseconds: 10), (_) {
      // 現在のキー状態を更新
      for (final vk in _keyStates.keys) {
        final isPressed = (GetAsyncKeyState(vk) & 0x8000) != 0;
        _keyStates[vk] = isPressed;
      }

      for (final combo in _combos) {
        final isPressedNow = combo.keys.every((k) => _keyStates[k] == true);

        if (isPressedNow && !combo.isActive) {
          combo.isActive = true;
          combo.callback.call(ComboEventType.down);
        } else if (!isPressedNow && combo.isActive) {
          combo.isActive = false;
          combo.callback.call(ComboEventType.up);
        }
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _isRunning = false;
  }

  void dispose() {
    unregisterAll();
  }
}

class _ComboEntry {
  final List<int> keys;
  final ComboCallback callback;

  bool isActive = false;

  _ComboEntry(this.keys, this.callback);
}

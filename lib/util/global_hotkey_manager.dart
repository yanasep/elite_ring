import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

enum ComboEventType { down, up }

typedef ComboCallback = void Function(ComboEventType event);

final globalHotKeyManager = GlobalHotKeyManager();

class GlobalHotKeyManager {
  static final GlobalHotKeyManager _instance = GlobalHotKeyManager._();
  factory GlobalHotKeyManager() => _instance;
  GlobalHotKeyManager._();

  /// Keeps transient recording separate from the app's saved shortcut.
  GlobalHotKeyManager.recorder();

  final List<_ComboEntry> _combos = [];
  void Function()? _stop;

  /// Records input only while the settings window has focus.
  void record(void Function(int key, bool down) callback) {
    unregisterAll();
    _startIsolate(recording: callback);
  }

  List<_ComboConfig>? _currentConfigs;

  void registerHotKey(List<int> vkCodes, ComboCallback callback) {
    _combos.add(_ComboEntry(_combos.length, vkCodes, callback));
    _currentConfigs = _combos.map((c) => _ComboConfig(c.id, c.keys)).toList();
    _restartIsolate();
  }

  void unregisterAll() {
    _combos.clear();
    _currentConfigs = null;
    _stopIsolate();
  }

  void _restartIsolate() {
    _stopIsolate();
    if (_combos.isNotEmpty) _startIsolate();
  }

  Future<void> _startIsolate({void Function(int, bool)? recording}) async {
    final port = ReceivePort();
    final window = recording == null ? 0 : GetForegroundWindow();
    if (recording != null && !_ownsWindow(window)) {
      port.close();
      return;
    }
    int? thread;
    var stopped = false;
    // GetMessage blocks the isolate. Wake it so finally can remove the hooks.
    void stop() {
      stopped = true;
      if (thread case final id?) {
        PostThreadMessage(id, WM_QUIT, 0, 0);
        port.close();
      }
    }

    _stop = stop;
    port.listen((message) {
      if (message is int) {
        thread = message;
        if (stopped) stop();
      } else if (!stopped && message is _EventMessage) {
        if (recording != null) {
          recording(message.id, message.event == ComboEventType.down);
        } else {
          _combos[message.id].callback(message.event);
        }
      }
    });
    final data = _SpawnData(port.sendPort, _currentConfigs ?? [], window);
    await Isolate.spawn(_hookIsolateEntry, data);
  }

  bool _ownsWindow(int window) {
    final process = calloc<Uint32>();
    try {
      GetWindowThreadProcessId(window, process);
      return process.value == GetCurrentProcessId();
    } finally {
      calloc.free(process);
    }
  }

  void _stopIsolate() {
    _stop?.call();
    _stop = null;
  }

  void dispose() => unregisterAll();
}

class _ComboEntry {
  final int id;
  final List<int> keys;
  final ComboCallback callback;
  _ComboEntry(this.id, this.keys, this.callback);
}

// --- Isolate Logic ---

class _SpawnData {
  final SendPort mainSendPort;
  final List<_ComboConfig> combos;
  final int window;
  _SpawnData(this.mainSendPort, this.combos, this.window);
}

class _ComboConfig {
  final int id;
  final List<int> keys;
  _ComboConfig(this.id, this.keys);
}

class _EventMessage {
  final int id;
  final ComboEventType event;
  _EventMessage(this.id, this.event);
}

class _IsolateCombo {
  final int id;
  final List<int> keys;
  bool isActive = false;
  _IsolateCombo(this.id, this.keys);
}

// Global state in Isolate
final List<_IsolateCombo> _isoCombos = [];
final Int8List _isoKeyStates = Int8List(256);
SendPort? _isoSendPort;
int _isoHHKKybd = 0;
int _isoHHKMouse = 0;
int _recordWindow = 0;

void _hookIsolateEntry(_SpawnData data) {
  _isoSendPort = data.mainSendPort;
  _recordWindow = data.window;
  bool needsKeyboard = data.window != 0;
  bool needsMouse = data.window != 0;

  for (final config in data.combos) {
    _isoCombos.add(_IsolateCombo(config.id, config.keys));
    for (final vk in config.keys) {
      if (vk == 0x01 || vk == 0x02 || vk == 0x04 || vk == 0x05 || vk == 0x06) {
        needsMouse = true;
      } else {
        needsKeyboard = true;
      }
      _isoKeyStates[vk] = (GetAsyncKeyState(vk) & 0x8000) != 0 ? 1 : 0;
    }
  }

  NativeCallable<IntPtr Function(Int32, IntPtr, IntPtr)>? kbC;
  NativeCallable<IntPtr Function(Int32, IntPtr, IntPtr)>? msC;

  if (needsKeyboard) {
    kbC = NativeCallable.isolateLocal(_kbHookProc, exceptionalReturn: 0);
    _isoHHKKybd = SetWindowsHookEx(
      WH_KEYBOARD_LL,
      kbC.nativeFunction.cast(),
      GetModuleHandle(nullptr),
      0,
    );
  }
  if (needsMouse) {
    msC = NativeCallable.isolateLocal(_msHookProc, exceptionalReturn: 0);
    _isoHHKMouse = SetWindowsHookEx(
      WH_MOUSE_LL,
      msC.nativeFunction.cast(),
      GetModuleHandle(nullptr),
      0,
    );
  }

  final msg = calloc<MSG>();
  try {
    PeekMessage(msg, 0, 0, 0, PM_NOREMOVE);
    data.mainSendPort.send(GetCurrentThreadId());
    while (GetMessage(msg, 0, 0, 0) > 0) {
      TranslateMessage(msg);
      DispatchMessage(msg);
    }
  } finally {
    if (_isoHHKKybd != 0) UnhookWindowsHookEx(_isoHHKKybd);
    if (_isoHHKMouse != 0) UnhookWindowsHookEx(_isoHHKMouse);
    kbC?.close();
    msC?.close();
    calloc.free(msg);
  }
}

int _kbHookProc(int nCode, int wParam, int lParam) {
  if (nCode != 0) return CallNextHookEx(_isoHHKKybd, nCode, wParam, lParam);

  final vk = Pointer<KBDLLHOOKSTRUCT>.fromAddress(lParam).ref.vkCode;
  if (vk >= 0 && vk < 256) {
    _isoKeyStates[vk] = (wParam == 0x0100 || wParam == 0x0104)
        ? 1
        : 0; // WM_KEYDOWN/SYSKEYDOWN
    if (_checkCombos(vk, wParam)) return 1;
  }
  return CallNextHookEx(_isoHHKKybd, nCode, wParam, lParam);
}

int _msHookProc(int nCode, int wParam, int lParam) {
  // Ultra-fast skip for mouse move (0x0200)
  if (nCode != 0 || wParam == 0x0200) {
    return CallNextHookEx(_isoHHKMouse, nCode, wParam, lParam);
  }

  if (wParam == 0x020B || wParam == 0x020C) {
    // WM_XBUTTONDOWN / WM_XBUTTONUP
    final mouse = Pointer<MSLLHOOKSTRUCT>.fromAddress(lParam);
    final vk = ((mouse.ref.mouseData >> 16) & 0xFFFF == 1)
        ? 0x05
        : 0x06; // VK_XBUTTON1 / XBUTTON2
    _isoKeyStates[vk] = (wParam == 0x020B) ? 1 : 0;
    if (_checkCombos(vk, wParam)) return 1;
  }
  return CallNextHookEx(_isoHHKMouse, nCode, wParam, lParam);
}

final _suppressed = <int>{};

bool _checkCombos(int vk, int msg) {
  // Only swallow releases for keys whose press was consumed.
  final isD = (msg == 0x0100 || msg == 0x0104 || msg == 0x020B);
  final isU = (msg == 0x0101 || msg == 0x0105 || msg == 0x020C);

  if (_recordWindow != 0) {
    if (GetForegroundWindow() != _recordWindow ||
        vk < 5 ||
        vk > 254 ||
        const {7, 16, 17, 18}.contains(vk)) {
      return false;
    }
    if (isD && !_suppressed.add(vk)) return true;
    if (isU && !_suppressed.remove(vk)) return false;
    _isoSendPort?.send(
      _EventMessage(vk, isD ? ComboEventType.down : ComboEventType.up),
    );
    return true;
  }

  for (final c in _isoCombos) {
    bool hasVk = false;
    bool allP = true;
    for (final k in c.keys) {
      if (k == vk) hasVk = true;
      if (_isoKeyStates[k] == 0) allP = false;
    }
    if (!hasVk) continue;

    if (allP && !c.isActive && isD) {
      c.isActive = true;
      _isoSendPort?.send(_EventMessage(c.id, ComboEventType.down));
      _suppressed.add(vk);
    } else if (!allP && c.isActive && isU) {
      c.isActive = false;
      _isoSendPort?.send(_EventMessage(c.id, ComboEventType.up));
    }
  }
  return isU ? _suppressed.remove(vk) : _suppressed.contains(vk);
}

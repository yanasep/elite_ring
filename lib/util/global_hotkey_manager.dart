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

  final List<_ComboEntry> _combos = [];
  bool _isRunning = false;
  Isolate? _isolate;
  ReceivePort? _receivePort;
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

  Future<void> _startIsolate() async {
    if (_isRunning) return;
    _isRunning = true;

    _receivePort = ReceivePort();
    _receivePort!.listen((message) {
      if (message is _EventMessage) {
        _combos[message.id].callback(message.event);
      }
    });

    final spawnData = _SpawnData(_receivePort!.sendPort, _currentConfigs!);
    _isolate = await Isolate.spawn(_hookIsolateEntry, spawnData);
  }

  void _stopIsolate() {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _receivePort?.close();
    _receivePort = null;
    _isRunning = false;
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
  _SpawnData(this.mainSendPort, this.combos);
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

void _hookIsolateEntry(_SpawnData data) {
  _isoSendPort = data.mainSendPort;
  bool needsKeyboard = false;
  bool needsMouse = false;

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
    while (GetMessage(msg, 0, 0, 0) != 0) {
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

bool _checkCombos(int vk, int msg) {
  bool sw = false;
  final isD = (msg == 0x0100 || msg == 0x0104 || msg == 0x020B);
  final isU = (msg == 0x0101 || msg == 0x0105 || msg == 0x020C);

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
      sw = true;
    } else if (!allP && c.isActive && isU) {
      c.isActive = false;
      _isoSendPort?.send(_EventMessage(c.id, ComboEventType.up));
      sw = true;
    } else if (c.isActive && isD) {
      sw = true;
    }
  }
  return sw;
}

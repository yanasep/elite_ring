import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:elite_ring/util/global_hotkey_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

String _name(int key) => switch (key) {
  5 => 'Mouse 4',
  6 => 'Mouse 5',
  8 => 'Backspace',
  9 => 'Tab',
  13 => 'Enter',
  20 => 'Caps Lock',
  27 => 'Esc',
  32 => 'Space',
  33 => 'Page Up',
  34 => 'Page Down',
  35 => 'End',
  36 => 'Home',
  37 => 'Left',
  38 => 'Up',
  39 => 'Right',
  40 => 'Down',
  45 => 'Insert',
  46 => 'Delete',
  91 => 'Left Win',
  92 => 'Right Win',
  160 => 'Left Shift',
  161 => 'Right Shift',
  162 => 'Left Ctrl',
  163 => 'Right Ctrl',
  164 => 'Left Alt',
  165 => 'Right Alt',
  >= 48 && <= 57 || >= 65 && <= 90 => String.fromCharCode(key),
  >= 96 && <= 105 => 'Num ${key - 96}',
  >= 112 && <= 135 => 'F${key - 111}',
  _ => 'VK 0x${key.toRadixString(16).toUpperCase()}',
};

String _label(Iterable<int> keys) => keys.map(_name).join(' + ');

/// Edits the global shortcut without changing the live binding until save.
class ActivationSettings extends StatelessWidget {
  /// Shares the pending edits with the other settings tabs.
  const ActivationSettings({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  /// Current editing session.
  final SettingsDraft draft;

  /// Refreshes validation and save controls.
  final VoidCallback onChanged;

  void _set(List<int> keys) {
    draft.activationKeys = keys;
    onChanged();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Hold to show ring', style: Theme.of(context).textTheme.titleSmall),
      Text(_label(draft.activationKeys)),
      Wrap(
        children: [
          OutlinedButton(
            onPressed: () async {
              final keys = await showDialog<List<int>>(
                context: context,
                builder: (_) => const _Recorder(),
              );
              if (keys != null && context.mounted) _set(keys);
            },
            child: const Text('Record shortcut'),
          ),
          TextButton(
            onPressed: listEquals(draft.activationKeys, RingConfig.defaultKeys)
                ? null
                : () => _set(RingConfig.defaultKeys),
            child: const Text('Reset shortcut'),
          ),
        ],
      ),
    ],
  );
}

class _Recorder extends StatefulWidget {
  const _Recorder();

  @override
  State<_Recorder> createState() => _RecorderState();
}

class _RecorderState extends State<_Recorder> {
  final _manager = GlobalHotKeyManager.recorder();
  late final AppLifecycleListener _lifecycle;
  final _held = <int>{};
  List<int> _keys = [];

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () {
        // A release outside the settings window will not reach the recorder.
        _manager.unregisterAll();
        if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.pop(context);
      },
    );
    _manager.record((key, down) {
      if (down && _held.add(key)) {
        setState(() => _keys = _held.toList());
      } else if (!down && _held.remove(key)) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _manager.unregisterAll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Record shortcut'),
    scrollable: true,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hold keyboard keys or mouse side buttons together, then release.',
        ),
        const SizedBox(height: 16),
        Text(
          _keys.isEmpty ? 'Waiting for input…' : _label(_keys),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        const Text(
          'This global shortcut can block input in other apps. '
          'Modifiers can also select a ring layer.',
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _keys.isEmpty || _held.isNotEmpty
            ? null
            : () => Navigator.pop(context, _keys),
        child: const Text('Use shortcut'),
      ),
    ],
  );
}

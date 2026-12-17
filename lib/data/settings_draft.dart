import 'dart:convert';

import 'package:elite_ring/data/settings.dart';
import 'package:flutter/foundation.dart';

typedef _Json = Map<String, dynamic>;
typedef _Slot = ({int? sourceIndex, ActionConfig action});

/// Unsaved edits for one settings session. The running ring stays untouched.
class SettingsDraft {
  /// Starts with the layers and commands currently used by the ring.
  SettingsDraft(this.original)
    : secondaryCommand = original.secondaryButtonCommand;

  /// The configuration at the time the editor was opened.
  final RingConfig original;

  /// Only dimensions that have been edited are written back.
  final layout = <String, double>{};

  /// Command used by the right mouse button, or null to disable it.
  CommandConfig? secondaryCommand;

  // A missing entry is unchanged. Null removes a modifier override.
  final _edits = <ModifierKey?, List<_Slot>?>{};

  bool get _secondaryChanged =>
      secondaryCommand != original.secondaryButtonCommand;

  /// Whether anything needs saving.
  bool get hasChanges =>
      layout.isNotEmpty || _edits.isNotEmpty || _secondaryChanged;

  /// Editing just the right-click command does not depend on cursor distance.
  bool get hasValidRange {
    if (layout.isEmpty && !_hasEditedActions) return true;
    final values = dimensions;
    return values['innerRadius']! < values['outerRadius']!;
  }

  bool get _hasEditedActions =>
      _edits.values.any((slots) => slots?.isNotEmpty ?? false);

  /// The legacy defaults leave no selectable area for a new ring.
  bool get usesInitialDistance =>
      original.innerRadius == 10 &&
      original.outerRadius == 10 &&
      !layout.containsKey('outerRadius') &&
      original.layers.every((layer) => layer.actions.isEmpty) &&
      _hasEditedActions;

  /// Current dimensions, including any slider edits.
  Map<String, double> get dimensions => {
    'radius': original.radius,
    'innerRadius': original.innerRadius,
    'outerRadius': usesInitialDistance ? 180 : original.outerRadius,
    'iconSize': original.iconSize,
    ...layout,
  };

  ActionLayerConfig? _originalLayer(ModifierKey? key) =>
      original.layers.where((layer) => layer.modifierKey == key).firstOrNull;

  /// Whether a layer is explicitly defined, even if it has no actions.
  bool hasLayer(ModifierKey? key) => _edits.containsKey(key)
      ? _edits[key] != null
      : _originalLayer(key) != null;

  /// Returns only this layer's actions, never the default layer's fallback.
  List<ActionConfig> actions(ModifierKey? key) {
    if (!_edits.containsKey(key)) {
      return _originalLayer(key)?.actions ?? const [];
    }
    return [for (final slot in _edits[key] ?? const <_Slot>[]) slot.action];
  }

  List<_Slot> _edit(ModifierKey? key) {
    if (_edits.containsKey(key)) return _edits[key] ??= [];
    return _edits[key] = [
      for (final (i, action) in actions(key).indexed)
        (sourceIndex: i, action: action),
    ];
  }

  /// Appends a new action, or replaces a slot without losing its metadata.
  void put(ModifierKey? key, ActionConfig action, {int? index}) {
    final slots = _edit(key);
    if (index == null) {
      slots.add((sourceIndex: null, action: action));
    } else {
      slots[index] = (sourceIndex: slots[index].sourceIndex, action: action);
    }
  }

  /// Moves an action to its final index in clockwise order.
  void move(ModifierKey? key, int from, int to) {
    final slots = _edit(key);
    slots.insert(to, slots.removeAt(from));
  }

  /// Removes an action without changing the layer's fallback behavior.
  void remove(ModifierKey? key, int index) {
    final slots = _edit(key)..removeAt(index);
    if (slots.isEmpty && _originalLayer(key) == null) _edits.remove(key);
  }

  /// Restores fallback to the default ring when this key is pressed.
  void resetLayer(ModifierKey key) {
    if (_originalLayer(key) == null) {
      _edits.remove(key);
    } else {
      _edits[key] = null;
    }
  }

  /// Applies the draft to the latest JSON, preserving unedited fields.
  ///
  /// Slot indices refer to the originally loaded order. Reject concurrent
  /// changes to the same actions instead of attaching data to the wrong slot.
  void applyTo(Map<String, dynamic> latest, Map<String, dynamic> loaded) {
    final updates = {...layout, if (usesInitialDistance) 'outerRadius': 180.0};
    for (final key in updates.keys) {
      _checkUnchanged(loaded[key], latest[key]);
    }
    latest.addAll(updates);
    if (_secondaryChanged) {
      const field = 'secondaryButtonCommand';
      _checkUnchanged(loaded[field], latest[field]);
      if (secondaryCommand case final command?) {
        latest[field] = _commandJson(command, latest[field] as _Json?);
      } else {
        latest.remove(field);
      }
    }
    if (_edits.isEmpty) return;
    final layers = latest['layers'] as List? ?? <dynamic>[];
    for (final MapEntry(key: key, value: slots) in _edits.entries) {
      final before = _findLayer(loaded['layers'] as List?, key);
      final layer = _findLayer(layers, key);
      _checkUnchanged(before?['actions'], layer?['actions']);
      if (slots == null) {
        _checkUnchanged(before, layer);
        if (layer != null) layers.remove(layer);
        continue;
      }
      final source = layer?['actions'] as List? ?? const [];
      if (source.any((item) => item is! _Json)) {
        throw const FormatException('アクションの形式を確認してください。');
      }
      final next =
          layer ?? <String, dynamic>{if (key != null) 'modifierKey': key.name};
      final originalLayer = _originalLayer(key);
      next['actions'] = [
        for (final slot in slots) _actionJson(slot, source, originalLayer),
      ];
      if (layer == null) layers.add(next);
    }
    latest['layers'] = layers;
  }
}

_Json? _findLayer(List? layers, ModifierKey? key) => layers
    ?.whereType<_Json>()
    .where((layer) => ModifierKey.fromJson(layer['modifierKey']) == key)
    .firstOrNull;

void _checkUnchanged(Object? before, Object? current) {
  if (jsonEncode(before) != jsonEncode(current)) {
    throw const FormatException(
      'config.json が外部で変更されました。設定を閉じ、トレイの Refresh で再読み込みしてください。',
    );
  }
}

_Json _actionJson(_Slot slot, List source, ActionLayerConfig? layer) {
  final index = slot.sourceIndex;
  final raw = index == null ? <String, dynamic>{} : source[index] as _Json;
  final before = index == null ? null : layer?.actions[index];
  final action = slot.action;
  if (identical(before, action)) return raw;
  return {
    ...raw,
    if (before?.label != action.label) 'label': action.label,
    if (before?.iconCodeOrPath != action.iconCodeOrPath)
      'icon': action.iconCodeOrPath,
    if (before?.isColorIcon != action.isColorIcon)
      'isColorIcon': action.isColorIcon,
    if (before?.command != action.command)
      'command': _commandJson(action.command, raw['command'] as _Json?),
  };
}

_Json _commandJson(CommandConfig command, _Json? raw) {
  if (command is UnknownCommandConfig) return command.values;
  final app = command as AppCommandConfig;
  if (raw?['type'] != AppCommandConfig.commandType) raw = null;
  final result = <String, dynamic>{...?raw, 'type': app.type};
  final old = AppCommandConfig.fromJson(raw ?? const {});

  void update(String field, Object? value, Object? previous) {
    if (previous == value) return;
    if (value == null) {
      result.remove(field);
    } else {
      result[field] = value;
    }
  }

  update('exe', app.targetExe, old.targetExe);
  update('class', app.targetClass, old.targetClass);
  update('run_target_type', app.runTargetType?.name, old.runTargetType?.name);
  update('run_target', app.runTarget, old.runTarget);
  update('forceShowSelector', app.forceShowSelector, old.forceShowSelector);
  if (!listEquals(app.excludeClasses, old.excludeClasses)) {
    result['excludeClasses'] = app.excludeClasses;
  }
  if (!listEquals(app.excludeExes, old.excludeExes)) {
    result['excludeExes'] = app.excludeExes;
  }
  return result;
}

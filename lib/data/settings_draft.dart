import 'dart:convert';

import 'package:elite_ring/data/settings.dart';
import 'package:flutter/foundation.dart';

typedef _Json = Map<String, dynamic>;
typedef _Origin = ({ModifierKey? key, int index});
typedef _Slot = ({_Origin? origin, ActionConfig action});

/// Unsaved edits for one settings session. The running ring stays untouched.
class SettingsDraft {
  /// Starts with the layers and commands currently used by the ring.
  SettingsDraft(this.original)
    : language = original.language,
      moveToCursorMonitor = original.moveToCursorMonitor,
      activationKeys = original.activationKeys,
      secondaryCommand = original.secondaryButtonCommand;

  /// Display language to apply on save.
  AppLanguage language;

  /// Shared window placement preference for all actions.
  bool moveToCursorMonitor;

  bool get _placementChanged =>
      moveToCursorMonitor != original.moveToCursorMonitor;

  /// Pending keys for opening the ring.
  List<int> activationKeys;

  bool get _keysChanged => !listEquals(activationKeys, original.activationKeys);

  /// The most recent disk snapshot compatible with the pending edits.
  final RingConfig original;

  /// Only dimensions that have been edited are written back.
  final layout = <String, double>{};

  /// Command used by the right mouse button, or null to disable it.
  CommandConfig? secondaryCommand;

  // A missing entry is unchanged. Null removes a modifier override.
  final _edits = <ModifierKey?, List<_Slot>?>{};

  bool get _secondaryChanged =>
      !_sameCommand(secondaryCommand, original.secondaryButtonCommand);

  /// Whether anything needs saving.
  bool get hasChanges =>
      language != original.language ||
      _placementChanged ||
      _keysChanged ||
      layout.isNotEmpty ||
      _edits.isNotEmpty ||
      _secondaryChanged;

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

  Map<String, double> get _initialDimensions => {
    'radius': original.radius,
    'innerRadius': original.innerRadius,
    'outerRadius': original.outerRadius,
    'iconSize': original.iconSize,
  };

  /// Current dimensions, including any slider edits.
  Map<String, double> get dimensions => {
    ..._initialDimensions,
    if (usesInitialDistance) 'outerRadius': 180,
    ...layout,
  };

  /// Returning a slider to its original value cancels that edit.
  void setDimension(String key, double value) {
    if (value == _initialDimensions[key]) {
      layout.remove(key);
    } else {
      layout[key] = value;
    }
  }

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
        (origin: (key: key, index: i), action: action),
    ];
  }

  /// Appends a new action, or replaces a slot without losing its metadata.
  void put(ModifierKey? key, ActionConfig action, {int? index}) {
    final slots = _edit(key);
    if (index == null) {
      slots.add((origin: null, action: action));
    } else {
      slots[index] = (origin: slots[index].origin, action: action);
    }
    _discardIfUnchanged(key);
  }

  /// Moves an action to its final index in clockwise order.
  void move(ModifierKey? key, int from, int to) {
    if (from == to) return;
    final slots = _edit(key);
    slots.insert(to, slots.removeAt(from));
    _discardIfUnchanged(key);
  }

  /// Appends the slot to another layer, retaining its original JSON identity.
  void moveToLayer(ModifierKey? from, int index, ModifierKey? to) {
    if (from == to) return;
    final slot = _edit(from).removeAt(index);
    _edit(to).add(slot);
    _discardIfUnchanged(from);
    _discardIfUnchanged(to);
  }

  /// Removes an action without changing the layer's fallback behavior.
  void remove(ModifierKey? key, int index) {
    _edit(key).removeAt(index);
    _discardIfUnchanged(key);
  }

  void _discardIfUnchanged(ModifierKey? key) {
    final slots = _edits[key]!;
    final before = _originalLayer(key)?.actions ?? const <ActionConfig>[];
    if (slots.length != before.length) return;
    for (final (i, slot) in slots.indexed) {
      if (slot.origin != (key: key, index: i)) return;
      final action = slot.action;
      final old = before[i];
      if (action.label != old.label ||
          action.iconCodeOrPath != old.iconCodeOrPath ||
          action.isColorIcon != old.isColorIcon ||
          !_sameCommand(action.command, old.command)) {
        return;
      }
    }
    _edits.remove(key);
  }

  /// Restores fallback to the default ring when this key is pressed.
  void resetLayer(ModifierKey key) {
    if (_originalLayer(key) == null) {
      _edits.remove(key);
    } else {
      _edits[key] = null;
    }
  }

  /// Carries pending edits over to [next] unless the same fields changed.
  /// Layer edits are atomic because slot indices refer to the original order.
  SettingsDraft? rebase(RingConfig next) {
    final updated = SettingsDraft(next);
    if (language != original.language && language != next.language) {
      if (original.language != next.language) return null;
      updated.language = language;
    }
    if (_placementChanged) updated.moveToCursorMonitor = moveToCursorMonitor;
    if (_keysChanged && !listEquals(activationKeys, next.activationKeys)) {
      if (!listEquals(original.activationKeys, next.activationKeys)) {
        return null;
      }
      updated.activationKeys = activationKeys;
    }
    for (final entry in layout.entries) {
      final key = entry.key;
      final value = updated._initialDimensions[key];
      if (entry.value == value) continue;
      if (value != _initialDimensions[key]) return null;
      updated.layout[key] = entry.value;
    }
    if (_secondaryChanged &&
        !_sameCommand(secondaryCommand, next.secondaryButtonCommand)) {
      if (!_matches(
        original.source['secondaryButtonCommand'],
        next.source['secondaryButtonCommand'],
      )) {
        return null;
      }
      updated.secondaryCommand = secondaryCommand;
    }
    for (final MapEntry(key: key, value: slots) in _edits.entries) {
      final before = _findLayer(original.source['layers'] as List?, key);
      final after = _findLayer(next.source['layers'] as List?, key);
      if (!_matches(before?['actions'], after?['actions']) ||
          (slots == null && !_matches(before, after))) {
        return null;
      }
      updated._edits[key] = slots?.toList();
    }
    return updated;
  }

  /// Applies the draft to the latest JSON, preserving unedited fields.
  ///
  /// Slot indices refer to the originally loaded order. Reject concurrent
  /// changes to the same actions instead of attaching data to the wrong slot.
  void applyTo(Map<String, dynamic> latest) {
    final loaded = original.source;
    final updates = {...layout, if (usesInitialDistance) 'outerRadius': 180.0};
    for (final key in updates.keys) {
      _checkUnchanged(loaded[key], latest[key]);
    }
    latest.addAll(updates);
    if (language != original.language) {
      _checkUnchanged(loaded['language'], latest['language']);
      latest['language'] = language.name;
    }
    if (_placementChanged) {
      const field = 'moveToCursorMonitor';
      _checkUnchanged(loaded[field], latest[field]);
      latest[field] = moveToCursorMonitor;
    }
    if (_keysChanged) {
      const field = 'activationKeys';
      _checkUnchanged(loaded[field], latest[field]);
      latest[field] = activationKeys;
    }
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
      final source = before?['actions'] as List? ?? const [];
      if (source.any((item) => item is! _Json)) {
        throw const FormatException('Invalid action in config.json.');
      }
      if (slots == null) {
        _checkUnchanged(before, layer);
        if (layer != null) layers.remove(layer);
        continue;
      }
      final next =
          layer ?? <String, dynamic>{if (key != null) 'modifierKey': key.name};
      next['actions'] = [
        for (final slot in slots) _serializeSlot(slot, loaded),
      ];
      if (layer == null) layers.add(next);
    }
    latest['layers'] = layers;
  }

  // Read from the immutable snapshot even if the source was already rewritten.
  _Json _serializeSlot(_Slot slot, _Json loaded) {
    final origin = slot.origin;
    if (origin == null) return _actionJson(slot.action, {}, null);
    final layer = _findLayer(loaded['layers'] as List?, origin.key)!;
    final raw = (layer['actions'] as List)[origin.index] as _Json;
    final before = _originalLayer(origin.key)!.actions[origin.index];
    return _actionJson(slot.action, raw, before);
  }
}

_Json? _findLayer(List? layers, ModifierKey? key) => layers
    ?.whereType<_Json>()
    .where((layer) => ModifierKey.fromJson(layer['modifierKey']) == key)
    .firstOrNull;

bool _matches(Object? before, Object? current) =>
    jsonEncode(before) == jsonEncode(current);

void _checkUnchanged(Object? before, Object? current) {
  if (!_matches(before, current)) {
    throw const FormatException('config.json changed externally.');
  }
}

bool _sameCommand(CommandConfig? a, CommandConfig? b) {
  if (identical(a, b)) return true;
  if (a is! AppCommandConfig || b is! AppCommandConfig) return false;
  return a.targetExe == b.targetExe &&
      a.targetClass == b.targetClass &&
      a.runTarget == b.runTarget &&
      a.runTargetType == b.runTargetType &&
      a.forceShowSelector == b.forceShowSelector &&
      listEquals(a.excludeClasses, b.excludeClasses) &&
      listEquals(a.excludeExes, b.excludeExes);
}

_Json _actionJson(ActionConfig action, _Json raw, ActionConfig? before) {
  if (identical(before, action)) return raw;
  return {
    ...raw,
    if (before?.label != action.label) 'label': action.label,
    if (before?.iconCodeOrPath != action.iconCodeOrPath)
      'icon': action.iconCodeOrPath,
    if (before?.isColorIcon != action.isColorIcon)
      'isColorIcon': action.isColorIcon,
    if (!_sameCommand(before?.command, action.command))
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

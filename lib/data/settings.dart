/// Display language, with automatic selection for existing configurations.
enum AppLanguage { system, en, ja }

class RingConfig {
  /// Shared display language for the window, tray and notifications.
  final AppLanguage language;

  /// Moves activated windows to the pointer's monitor for all actions.
  final bool moveToCursorMonitor;

  /// Windows virtual keys held together to display the ring.
  final List<int> activationKeys;

  /// The second mouse side button.
  static const defaultKeys = [6];

  /// Reject generic modifier codes and unsupported mouse buttons.
  static List<int> parseKeys(Object? value) {
    if (value == null) return defaultKeys;
    if (value is! List ||
        value.isEmpty ||
        value.any(
          (k) =>
              k is! int ||
              k < 5 ||
              k > 254 ||
              const {7, 16, 17, 18}.contains(k),
        ) ||
        value.toSet().length != value.length) {
      throw const FormatException('Invalid activationKeys.');
    }
    return List<int>.unmodifiable(value);
  }

  /// The disk snapshot used to detect conflicts, including unknown JSON fields.
  final Map<String, dynamic> source;
  final List<ActionLayerConfig> layers;
  final CommandConfig? secondaryButtonCommand;
  final double radius;
  final double innerRadius;
  final double outerRadius;
  final double iconSize;

  RingConfig({
    this.source = const {},
    this.language = AppLanguage.system,
    required this.layers,
    this.activationKeys = defaultKeys,
    this.moveToCursorMonitor = true,
    this.secondaryButtonCommand,
    double? radius,
    double? innerRadius,
    double? outerRadius,
    double? iconSize,
  }) : radius = radius ?? 100,
       innerRadius = innerRadius ?? 10,
       outerRadius = outerRadius ?? 10,
       iconSize = iconSize ?? 56;

  List<ActionConfig> get actions => actionsForModifier(null);

  List<ModifierKey> get modifierKeys {
    return [
      for (final layer in layers)
        if (layer.modifierKey != null) layer.modifierKey!,
    ];
  }

  List<ActionConfig> actionsForModifier(ModifierKey? modifierKey) {
    final matchingLayer = _findLayer(modifierKey);
    if (matchingLayer != null) {
      return matchingLayer.actions;
    }

    return _findLayer(null)?.actions ?? const [];
  }

  ActionLayerConfig? _findLayer(ModifierKey? modifierKey) {
    for (final layer in layers) {
      if (layer.modifierKey == modifierKey) {
        return layer;
      }
    }
    return null;
  }
}

class ActionLayerConfig {
  final ModifierKey? modifierKey;
  final List<ActionConfig> actions;

  const ActionLayerConfig({required this.modifierKey, required this.actions});

  factory ActionLayerConfig.fromJson(Map<String, dynamic> json) {
    final actions = json['actions'] as List<dynamic>? ?? const [];
    return ActionLayerConfig(
      modifierKey: ModifierKey.fromJson(json['modifierKey']),
      actions: actions
          .whereType<Map<String, dynamic>>()
          .map(ActionConfig.fromJson)
          .toList(),
    );
  }
}

enum ModifierKey {
  alt,
  control,
  shift,
  meta;

  static ModifierKey? fromJson(Object? value) {
    if (value == null) return null;

    final normalized = value.toString().trim().toLowerCase();
    switch (normalized) {
      case '':
      case 'default':
      case 'none':
      case 'null':
        return null;
      case 'alt':
      case 'option':
        return ModifierKey.alt;
      case 'ctrl':
      case 'control':
        return ModifierKey.control;
      case 'shift':
        return ModifierKey.shift;
      case 'cmd':
      case 'command':
      case 'meta':
      case 'win':
      case 'windows':
        return ModifierKey.meta;
      default:
        throw FormatException('Unknown modifier key: $value');
    }
  }
}

class ActionConfig {
  final String iconCodeOrPath;
  final String label;
  final CommandConfig command;
  final bool isColorIcon;

  ActionConfig({
    required this.iconCodeOrPath,
    required this.label,
    required this.command,
    required this.isColorIcon,
  });

  factory ActionConfig.fromJson(Map<String, dynamic> json) {
    return ActionConfig(
      iconCodeOrPath: json['icon'] as String? ?? '',
      label: json['label'] as String? ?? '',
      command: CommandConfig.fromJson(
        json['command'] as Map<String, dynamic>? ?? const {},
      ),
      isColorIcon: json['isColorIcon'] as bool? ?? false,
    );
  }
}

sealed class CommandConfig {
  const CommandConfig();

  String get type;

  static CommandConfig fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String?;
    switch (type) {
      case AppCommandConfig.commandType:
        return AppCommandConfig.fromJson(json);
      default:
        return UnknownCommandConfig(type: type, values: Map.of(json));
    }
  }
}

class AppCommandConfig extends CommandConfig {
  static const commandType = 'app';

  final String? targetClass;
  final String? targetExe;
  final List<String> excludeClasses;
  final List<String> excludeExes;
  final bool forceShowSelector;
  final RunTargetType? runTargetType;
  final String? runTarget;

  const AppCommandConfig({
    this.targetClass,
    this.targetExe,
    this.excludeClasses = const [],
    this.excludeExes = const [],
    this.forceShowSelector = false,
    this.runTargetType,
    this.runTarget,
  });

  factory AppCommandConfig.fromJson(Map<String, dynamic> json) {
    final runTargetType = RunTargetType.fromJson(json['run_target_type']);
    final runTarget = json['run_target'] as String?;

    return AppCommandConfig(
      targetClass: json['class'] as String?,
      targetExe: json['exe'] as String?,
      excludeClasses: _stringListFromJson(json['excludeClasses']),
      excludeExes: _stringListFromJson(json['excludeExes']),
      forceShowSelector: json['forceShowSelector'] as bool? ?? false,
      runTargetType: runTargetType,
      runTarget: runTarget,
    );
  }

  @override
  String get type => commandType;

  AppCommandConfig replaceStrings(String Function(String value) replace) {
    return AppCommandConfig(
      targetClass: _replaceNullable(targetClass, replace),
      targetExe: _replaceNullable(targetExe, replace),
      excludeClasses: excludeClasses.map(replace).toList(),
      excludeExes: excludeExes.map(replace).toList(),
      forceShowSelector: forceShowSelector,
      runTargetType: runTargetType,
      runTarget: _replaceNullable(runTarget, replace),
    );
  }
}

enum RunTargetType {
  exe,
  command,
  appId,
  invalid;

  static RunTargetType? fromJson(Object? value) {
    if (value == null) return null;

    return switch (value.toString().trim().toLowerCase()) {
      '' => null,
      'exe' => RunTargetType.exe,
      'command' => RunTargetType.command,
      'appid' => RunTargetType.appId,
      _ => RunTargetType.invalid,
    };
  }
}

class UnknownCommandConfig extends CommandConfig {
  final String? _type;
  final Map<String, dynamic> values;

  const UnknownCommandConfig({required String? type, required this.values})
    : _type = type;

  @override
  String get type => _type ?? '';
}

abstract final class CommandArgKeyword {
  static final defaultBrowserExe = "{browserExe}";
  static final homeDir = "{homeDir}";
}

List<String> _stringListFromJson(Object? value) {
  final list = value as List<dynamic>?;
  if (list == null) return const [];

  return [
    for (final item in list)
      if (item is String) item,
  ];
}

String? _replaceNullable(String? value, String Function(String value) replace) {
  if (value == null) return null;
  return replace(value);
}

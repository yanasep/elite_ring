class RingConfig {
  final List<ActionConfig> actions;
  final CommandConfig? secondaryButtonCommand;
  final double radius;
  final double innerRadius;
  final double outerRadius;
  final double iconSize;

  RingConfig({
    required this.actions,
    this.secondaryButtonCommand,
    double? radius,
    double? innerRadius,
    double? outerRadius,
    double? iconSize,
  }) : radius = radius ?? 100,
       innerRadius = innerRadius ?? 10,
       outerRadius = outerRadius ?? 10,
       iconSize = iconSize ?? 56;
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
  final String? runTarget;

  const AppCommandConfig({
    this.targetClass,
    this.targetExe,
    this.excludeClasses = const [],
    this.excludeExes = const [],
    this.forceShowSelector = false,
    this.runTarget,
  });

  factory AppCommandConfig.fromJson(Map<String, dynamic> json) {
    return AppCommandConfig(
      targetClass: json['class'] as String?,
      targetExe: json['exe'] as String?,
      excludeClasses: _stringListFromJson(json['excludeClasses']),
      excludeExes: _stringListFromJson(json['excludeExes']),
      forceShowSelector: json['forceShowSelector'] as bool? ?? false,
      runTarget: json['run_target'] as String?,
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
      runTarget: _replaceNullable(runTarget, replace),
    );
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

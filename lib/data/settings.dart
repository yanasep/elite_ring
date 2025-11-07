

class RingConfig {
  final List<ActionConfig> actions;
  final Map<String, dynamic>? seconaryButtonCommand;
  final double radius;
  final double innerRadius;
  final double outerRadius;
  final double iconSize;

  RingConfig({
    required this.actions,
    this.seconaryButtonCommand,
    double? radius,
    double? innerRadius,
    double? outerRadius,
    double? iconSize,
    }) : 
      radius = radius ?? 100,
      innerRadius = innerRadius ?? 10,
      outerRadius = outerRadius ?? 10,
      iconSize = iconSize ?? 56;
}

class ActionConfig {
  final String iconCodeOrPath;
  final String label;
  final Map<String, dynamic> args;
  final bool isColorIcon;

  ActionConfig({
    required this.iconCodeOrPath,
    required this.label,
    required this.args,
    required this.isColorIcon
  });
}

abstract final class CommandArgKeyword {
  static final defaultBrowserExe = "{browserExe}";
  static final homeDir = "{homeDir}";
}
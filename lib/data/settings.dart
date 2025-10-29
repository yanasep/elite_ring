

class RingConfig {
  final List<ActionConfig> actions;
  final double radius;
  final double innerRadius;
  final double outerRadius;

  RingConfig({
    required this.actions,
    double? radius,
    double? innerRadius,
    double? outerRadius,
    }) : radius = radius ?? 100,
      innerRadius = innerRadius ?? 10,
      outerRadius = outerRadius ?? 10;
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
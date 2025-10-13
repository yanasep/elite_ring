
class RingConfig {
  final List<ActionConfig> actions;
  final double radius;
  
  RingConfig({
    required this.actions,
    this.radius = 100,
  });
}

class ActionConfig {
  final String iconCodeOrPath;
  final String label;
  final String command;
  final List<String> args;

  ActionConfig({
    required this.iconCodeOrPath,
    required this.label,
    required this.command,
    required this.args,
  });
}

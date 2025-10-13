import 'package:flutter/material.dart';

class RingConfig {
  final List<ActionConfig> actions;
  final double radius;
  
  RingConfig({
    required this.actions,
    this.radius = 100,
  });
}

class ActionConfig {
  final IconData icon;
  final String label;
  final String command;
  final List<String> args;

  ActionConfig({
    required this.icon,
    required this.label,
    required this.command,
    required this.args,
  });
}

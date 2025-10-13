import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:elite_ring/data/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

class ConfigReposiroty extends AsyncNotifier<RingConfig> {

  @override
  FutureOr<RingConfig> build() async {
    await loadSettings();
    return state.requireValue;
  }

  Future loadSettings() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _loadSettingsCore());
  }
  
  Future<RingConfig> _loadSettingsCore() async {

    await Future.delayed(Duration(seconds: 1));

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/elite_ring/config.json');
    if (await file.exists()) {
      final jsonStr = await file.readAsString();
      final data = jsonDecode(jsonStr);
      double radius = (data['radius'] ?? 100).toDouble();
      var actionsList = data['actions'] as List;
      var actions = await Future.wait(actionsList.map((a) async {
        var icon = await _loadIcon(a['icon']);
        return ActionConfig(
                icon: icon,
                label: a['label'],
                command: a['command'] ?? "",
                args: (a['args'] as List?)?.cast<String>() ?? []
                );
      }).toList());

      return RingConfig(actions: actions, radius: radius);
    }

    return RingConfig(actions: []);
  }
    
  Future<IconData> _loadIcon(String name) async {
    
    // var i = Icons.folder;
    int? codePoint = int.tryParse(name);
    if (codePoint != null) {
      return IconData(codePoint, fontFamily: 'MaterialIcons');
    }

    // TODO: load from file

    return Icons.error;
  }
}

final configRepositoryProvider = AsyncNotifierProvider<ConfigReposiroty, RingConfig>(() {
  return ConfigReposiroty();
});
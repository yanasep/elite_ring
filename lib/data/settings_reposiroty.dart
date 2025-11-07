import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:elite_ring/data/settings.dart';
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

    // await Future.delayed(Duration(seconds: 1));

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/elite_ring/config.json');
    if (await file.exists()) {
      final jsonStr = await file.readAsString();
      final data = jsonDecode(jsonStr);
      var actionsList = data['actions'] as List;
      var actions = actionsList.map((a) {
        return ActionConfig(
          iconCodeOrPath: a['icon'],
          label: a['label'],
          args: a['command'] as Map<String, dynamic>,
          isColorIcon: a['isColorIcon'] as bool? ?? false
        );
      }).toList();
      
      return RingConfig(
        actions: actions,
        seconaryButtonCommand: data['seconaryButtonCommand'] as Map<String, dynamic>?,
        radius: (data['radius'] as num?)?.toDouble(), 
        innerRadius: (data['innerRadius'] as num?)?.toDouble(),
        outerRadius: (data['outerRadius'] as num?)?.toDouble(),
        iconSize: (data['iconSize'] as num?)?.toDouble(),
        );
    }

    return RingConfig(actions: []);
  }
}

final configRepositoryProvider = AsyncNotifierProvider<ConfigReposiroty, RingConfig>(() {
  return ConfigReposiroty();
});
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:elite_ring/data/settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

class ConfigRepository extends AsyncNotifier<RingConfig> {
  @override
  FutureOr<RingConfig> build() async {
    await loadSettings();
    return state.requireValue;
  }

  Future<void> loadSettings() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _loadSettingsCore());
  }

  Future<RingConfig> _loadSettingsCore() async {
    // await Future.delayed(Duration(seconds: 1));

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/elite_ring/config.json');
    if (await file.exists()) {
      final jsonStr = await file.readAsString();
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      final actionsList = data['actions'] as List<dynamic>? ?? [];
      final actions = actionsList.whereType<Map<String, dynamic>>().map((a) {
        return ActionConfig(
          iconCodeOrPath: a['icon'] as String? ?? '',
          label: a['label'] as String? ?? '',
          command: CommandConfig.fromJson(
            a['command'] as Map<String, dynamic>? ?? const {},
          ),
          isColorIcon: a['isColorIcon'] as bool? ?? false,
        );
      }).toList();

      final secondaryButtonCommand = data['secondaryButtonCommand'];

      return RingConfig(
        actions: actions,
        secondaryButtonCommand: secondaryButtonCommand is Map<String, dynamic>
            ? CommandConfig.fromJson(secondaryButtonCommand)
            : null,
        radius: (data['radius'] as num?)?.toDouble(),
        innerRadius: (data['innerRadius'] as num?)?.toDouble(),
        outerRadius: (data['outerRadius'] as num?)?.toDouble(),
        iconSize: (data['iconSize'] as num?)?.toDouble(),
      );
    }

    return RingConfig(actions: []);
  }
}

final configRepositoryProvider =
    AsyncNotifierProvider<ConfigRepository, RingConfig>(() {
      return ConfigRepository();
    });

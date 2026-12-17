import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

class ConfigRepository extends AsyncNotifier<RingConfig> {
  /// Uses the documents directory unless a specific file is supplied.
  ConfigRepository({File? file}) : _overrideFile = file;

  final File? _overrideFile;
  Map<String, dynamic> _loaded = {};

  @override
  FutureOr<RingConfig> build() async {
    await loadSettings();
    return state.requireValue;
  }

  Future<void> loadSettings() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _loadSettingsCore());
  }

  Future<Map<String, dynamic>> _read(File file) async => await file.exists()
      ? jsonDecode(await file.readAsString()) as Map<String, dynamic>
      : <String, dynamic>{'layers': []};

  Future<RingConfig> _loadSettingsCore() async {
    _loaded = await _read(await _file());
    return _parse(_loaded);
  }

  Future<File> _file() async {
    if (_overrideFile case final file?) return file;
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/elite_ring/config.json');
  }

  /// Commits layout and action edits together before updating the live ring.
  Future<void> save(SettingsDraft draft) async {
    if (!identical(draft.original, state.requireValue)) {
      throw const FormatException('設定が更新されました。設定画面を開き直してください。');
    }
    if (!draft.hasValidRange) {
      throw const FormatException('閉じる距離を無反応範囲より大きくしてください。');
    }
    final file = await _file();
    final data = await _read(file);
    draft.applyTo(data, _loaded);
    final config = _parse(data);
    await file.parent.create(recursive: true);
    final pending = File('${file.path}.tmp');
    await pending.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
      flush: true,
    );
    await pending.rename(file.path);
    _loaded = data;
    state = AsyncData(config);
  }

  RingConfig _parse(Map<String, dynamic> data) {
    final layerList = data['layers'] as List<dynamic>? ?? [];
    final layers = layerList
        .whereType<Map<String, dynamic>>()
        .map(ActionLayerConfig.fromJson)
        .toList();

    final secondaryButtonCommand = data['secondaryButtonCommand'];

    return RingConfig(
      layers: layers,
      secondaryButtonCommand: secondaryButtonCommand is Map<String, dynamic>
          ? CommandConfig.fromJson(secondaryButtonCommand)
          : null,
      radius: (data['radius'] as num?)?.toDouble(),
      innerRadius: (data['innerRadius'] as num?)?.toDouble(),
      outerRadius: (data['outerRadius'] as num?)?.toDouble(),
      iconSize: (data['iconSize'] as num?)?.toDouble(),
    );
  }
}

final configRepositoryProvider =
    AsyncNotifierProvider<ConfigRepository, RingConfig>(() {
      return ConfigRepository();
    });

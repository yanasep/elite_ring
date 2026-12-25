import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class ConfigRepository extends AsyncNotifier<RingConfig> {
  /// Uses the documents directory unless a specific file is supplied.
  ConfigRepository({File? file}) : _overrideFile = file;

  final File? _overrideFile;

  @override
  Future<RingConfig> build() => _loadSettingsCore();

  Future<void> loadSettings() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _loadSettingsCore());
  }

  Future<Map<String, dynamic>> _read(
    File file, {
    bool allowMissing = true,
  }) async {
    try {
      return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    } on PathNotFoundException {
      if (!allowMissing) rethrow;
      return {'layers': []};
    }
  }

  Future<RingConfig> _loadSettingsCore() async =>
      _parse(await _read(await configFile()));

  // Keep the last usable ring while an editor is writing incomplete JSON.
  // A manual refresh or a completed save supersedes an in-flight read.
  Future<void> _reload(File file, Ref watcher) async {
    final previous = state;
    if (previous.isLoading) return;
    final data = await _read(file, allowMissing: false);
    if (!watcher.mounted || !ref.mounted || !identical(previous, state)) return;
    if (jsonEncode(previous.asData?.value.source) == jsonEncode(data)) return;
    state = AsyncData(_parse(data));
  }

  /// Resolves the same file for reading, saving and external editing.
  Future<File> configFile() async {
    if (_overrideFile case final file?) return file;
    final dir = await getApplicationDocumentsDirectory();
    return File(path.join(dir.path, 'elite_ring', 'config.json'));
  }

  /// Returns the committed configuration used by the live ring and editor.
  Future<RingConfig> save(SettingsDraft draft) async {
    if (!identical(draft.original, state.requireValue)) {
      throw const FormatException('config.json changed externally.');
    }
    if (!draft.hasValidRange) {
      throw const FormatException('Close distance must exceed the dead zone.');
    }
    final file = await configFile();
    final data = await _read(file);
    draft.applyTo(data);
    final config = _parse(data);
    await file.parent.create(recursive: true);
    final pending = File('${file.path}.tmp');
    await pending.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
      flush: true,
    );
    await pending.rename(file.path);
    state = AsyncData(config);
    return config;
  }

  RingConfig _parse(Map<String, dynamic> data) {
    final layerList = data['layers'] as List<dynamic>? ?? [];
    final layers = layerList
        .whereType<Map<String, dynamic>>()
        .map(ActionLayerConfig.fromJson)
        .toList();

    final secondaryButtonCommand = data['secondaryButtonCommand'];

    return RingConfig(
      source: data,
      language: switch (data['language']) {
        'ja' => AppLanguage.ja,
        'en' => AppLanguage.en,
        _ => AppLanguage.system,
      },
      moveToCursorMonitor: data['moveToCursorMonitor'] as bool? ?? true,
      activationKeys: RingConfig.parseKeys(data['activationKeys']),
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

/// Shares the last loaded configuration between the ring and its editor.
final configRepositoryProvider =
    AsyncNotifierProvider<ConfigRepository, RingConfig>(
      ConfigRepository.new,
      // Invalid JSON won't change until the next external save or manual refresh.
      retry: (count, error) => error is FormatException
          ? null
          : ProviderContainer.defaultRetry(count, error),
    );

/// Watches only while Settings is visible. A warning clears on the next
/// successful read, even when the file was restored to its previous contents.
final configWatchProvider = StreamProvider.autoDispose<String?>((ref) async* {
  final repository = ref.watch(configRepositoryProvider.notifier);
  if (ref.watch(configRepositoryProvider.select((value) => value.isLoading))) {
    yield null;
    return;
  }
  final file = await repository.configFile();
  if (!ref.mounted) return;
  await for (final _ in _changes(file)) {
    if (!ref.mounted) return;
    try {
      await repository._reload(file, ref);
      yield null;
    } on PathNotFoundException {
      // A first-time user has no file until the first save.
      yield null;
    } on FileSystemException {
      yield 'Could not read config.json.';
    } on FormatException {
      yield 'Invalid config.json.';
    } on TypeError {
      yield 'Invalid config.json.';
    }
  }
});

// Watch the directory so replacing config.json via rename also triggers a read.
// Fall back to periodic checks on volumes without notification support.
Stream<void> _changes(File file) => Stream.multi((events) {
  Timer? debounce;
  Timer? fallback;
  void schedule() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 200), () => events.add(null));
  }

  void poll() {
    fallback ??= Timer.periodic(const Duration(seconds: 1), (_) => schedule());
  }

  final subscription = file.parent.watch().listen(
    (event) {
      if (path.equals(event.path, file.path) ||
          (event is FileSystemMoveEvent &&
              path.equals(event.destination ?? '', file.path))) {
        schedule();
      }
    },
    onError: (Object _) => poll(),
    onDone: poll,
  );
  // Catch edits made since the launcher last read the file.
  schedule();
  events.onCancel = () {
    debounce?.cancel();
    fallback?.cancel();
    return subscription.cancel();
  };
});

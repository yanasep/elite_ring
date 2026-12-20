import 'dart:io';

import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:elite_ring/data/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;
  late File file;
  late ProviderContainer container;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('elite_ring_watch');
    file = File('${directory.path}${Platform.pathSeparator}config.json');
    container = ProviderContainer(
      overrides: [
        configRepositoryProvider.overrideWith(
          () => ConfigRepository(file: file),
        ),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await directory.delete(recursive: true);
    });
  });

  RingConfig current() => container.read(configRepositoryProvider).requireValue;

  Future<void> until(bool Function() condition) async {
    final timeout = Stopwatch()..start();
    while (!condition()) {
      if (timeout.elapsed > const Duration(seconds: 5)) {
        fail('Timed out waiting for a settings update.');
      }
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
  }

  test('reloads writes and replacements only while Settings is open', () async {
    await file.writeAsString('{"radius":75}');
    final initial = await container.read(configRepositoryProvider.future);
    final watch = container.listen(configWatchProvider, (_, _) {});
    await container.read(configWatchProvider.future);
    expect(current(), same(initial));
    await file.writeAsString('{"radius":85}');
    await until(() => current().radius == 85);

    final replacement = File('${file.path}.tmp');
    await replacement.writeAsString('{"radius":95}');
    await replacement.rename(file.path);
    await until(() => current().radius == 95);
    watch.close();
    await container.pump();
    expect(container.exists(configWatchProvider), isFalse);
    await file.writeAsString('{"radius":105}');
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(current().radius, 95);
    container.listen(configWatchProvider, (_, _) {});
    await until(() => current().radius == 105);
  });

  test('watching during startup handles a burst of external saves', () async {
    await file.writeAsString('{"radius":75}');
    container.listen(configWatchProvider, (_, _) {});
    await container.read(configRepositoryProvider.future);
    final changes = <double>[];
    container.listen(configRepositoryProvider, (_, value) {
      changes.add(value.requireValue.radius);
    });
    await file.writeAsString('{"radius":80}');
    await file.writeAsString('{"radius":85}');
    await file.writeAsString('{"radius":90}');
    await until(() => current().radius == 90);
    expect(changes, [90]);
  });

  test('conflicting dimensions are kept until the two edits agree', () async {
    await file.writeAsString('{"radius":75,"outerRadius":200}');
    final initial = await container.read(configRepositoryProvider.future);
    final draft = SettingsDraft(initial)..setDimension('radius', 110);
    container.listen(configWatchProvider, (_, _) {});
    await container.read(configWatchProvider.future);
    await file.writeAsString('{"radius":92,"outerRadius":250}');
    await until(() => current().radius == 92);
    expect(draft.rebase(current()), isNull);
    expect(draft.dimensions['radius'], 110);
    await file.writeAsString('{"radius":110,"outerRadius":250}');
    await until(() => current().radius == 110);
    final resolved = draft.rebase(current())!;
    expect(resolved.hasChanges, isFalse);
    expect(resolved.dimensions['outerRadius'], 250);
  });

  test('keeps the last valid config and clears errors after repair', () async {
    await file.writeAsString('{"radius":75}');
    final initial = await container.read(configRepositoryProvider.future);
    final watch = container.listen(configWatchProvider, (_, _) {});
    await container.read(configWatchProvider.future);
    await file.writeAsString('{"radius":');
    await until(() => watch.read().value != null);
    expect(current(), same(initial));
    await file.writeAsString('{"radius":75}');
    await until(() => watch.read().value == null);
    expect(current(), same(initial));
    await file.writeAsString('{"radius":"bad"}');
    await until(() => watch.read().value != null);
    await file.writeAsString('{"radius":90}');
    await until(() => current().radius == 90);
    expect(watch.read().value, isNull);
  });

  test(
    'loads config.json created after the settings folder was missing',
    () async {
      file = File(
        '${directory.path}${Platform.pathSeparator}new'
        '${Platform.pathSeparator}config.json',
      );
      await container.read(configRepositoryProvider.future);
      container.listen(configWatchProvider, (_, _) {});
      await container.read(configWatchProvider.future);
      await file.parent.create();
      await file.writeAsString('{"radius":87}');
      await until(() => current().radius == 87);
    },
  );

  test('recovers if config.json was invalid before opening Settings', () async {
    await file.writeAsString('{');
    await expectLater(
      container.read(configRepositoryProvider.future),
      throwsFormatException,
    );
    container.listen(configWatchProvider, (_, _) {});
    await container.read(configWatchProvider.future);
    await file.writeAsString('{"radius":92}');
    await until(() => container.read(configRepositoryProvider).hasValue);
    expect(current().radius, 92);
  });

  test('merges a pending layer move with an external layout edit', () async {
    const layers = '"layers":[{"actions":[{"label":"A","extra":42}]}]';
    await file.writeAsString('{"outerRadius":200,$layers}');
    final initial = await container.read(configRepositoryProvider.future);
    final draft = SettingsDraft(initial)..moveToLayer(null, 0, ModifierKey.alt);
    container.listen(configWatchProvider, (_, _) {});
    await container.read(configWatchProvider.future);
    await file.writeAsString('{"outerRadius":220,$layers}');
    await until(() => current().outerRadius == 220);
    final merged = draft.rebase(current())!;
    expect(merged.actions(ModifierKey.alt).single.label, 'A');
    await container.read(configRepositoryProvider.notifier).save(merged);
    final saved = current();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(current(), same(saved));
    expect(saved.outerRadius, 220);
    expect(saved.source['layers'].last['actions'].single['extra'], 42);
  });
}

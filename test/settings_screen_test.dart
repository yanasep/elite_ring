import 'dart:convert';
import 'dart:io';

import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:elite_ring/data/settings_repository.dart';
import 'package:elite_ring/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cancel discards changes and save sends only edited fields', (
    tester,
  ) async {
    Map<String, double>? saved;
    var closed = false;
    Future<void> open() async {
      await tester.pumpWidget(
        MaterialApp(
          home: SettingsScreen(
            key: UniqueKey(),
            config: AsyncData(RingConfig(layers: [], outerRadius: 200)),
            onSave: (changes) async {
              saved = changes.layout;
            },
            onClose: () {
              closed = true;
            },
          ),
        ),
      );
      await tester.tap(find.byType(Slider).first);
      await tester.pumpAndSettle();
    }

    await open();
    await tester.tap(find.text('キャンセル'));
    expect(closed, isTrue);
    expect(saved, isNull);
    closed = false;
    await open();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(saved?.keys, ['radius']);
    expect(closed, isTrue);
  });

  test('layout save preserves custom fields and reloads from disk', () async {
    final dir = await Directory.systemTemp.createTemp('elite_ring_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/config.json');
    final data = {
      'layers': [
        {'actions': [], 'custom': 42},
      ],
      'secondaryButtonCommand': {'type': 'custom'},
      'outerRadius': 200,
    };
    await file.writeAsString(jsonEncode(data));
    final container = ProviderContainer(
      overrides: [
        configRepositoryProvider.overrideWith(
          () => ConfigRepository(file: file),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(configRepositoryProvider.future);
    final repo = container.read(configRepositoryProvider.notifier);
    final draft = SettingsDraft(
      container.read(configRepositoryProvider).requireValue,
    );
    draft.layout['radius'] = 125;
    await repo.save(draft);
    expect(jsonDecode(await file.readAsString()), {...data, 'radius': 125});
    await repo.loadSettings();
    expect(container.read(configRepositoryProvider).requireValue.radius, 125);
  });
}

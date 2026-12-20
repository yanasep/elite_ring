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
  Future<void> showSettings(
    WidgetTester tester,
    RingConfig config, {
    Future<void> Function(SettingsDraft)? onSave,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          config: AsyncData(config),
          onOpenConfig: () async {},
          onSave: onSave ?? (_) async => fail('Unexpected save'),
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  RingConfig configWithAction(String label) {
    final layer = {
      'modifierKey': 'alt',
      'actions': [
        {
          'label': label,
          'icon': '59530',
          'command': {'type': 'app', 'exe': 'app.exe'},
        },
      ],
    };
    return RingConfig(
      source: {
        'layers': [layer],
      },
      outerRadius: 200,
      layers: [ActionLayerConfig.fromJson(layer)],
    );
  }

  Future<void> openAlt(WidgetTester tester) async {
    await tester.tap(find.text('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alt'));
    await tester.pumpAndSettle();
  }

  testWidgets('reload keeps the active tab, modifier and unrelated edits', (
    tester,
  ) async {
    await showSettings(tester, configWithAction('Old'));
    await tester.tap(find.byType(Slider).first);
    await tester.pumpAndSettle();
    await openAlt(tester);
    expect(find.text('Old'), findsOneWidget);
    SettingsDraft? saved;
    final updated = configWithAction('New');
    await showSettings(tester, updated, onSave: (draft) async => saved = draft);
    expect(find.text('Old'), findsNothing);
    expect(find.text('New'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved!.original, same(updated));
    expect(saved!.layout.keys, ['radius']);
  });

  testWidgets('a change during an action dialog never retargets the edit', (
    tester,
  ) async {
    await showSettings(tester, configWithAction('Old'));
    await openAlt(tester);
    await tester.tap(find.text('Old'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Local');
    await showSettings(tester, configWithAction('External'));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Local'), findsOneWidget);
    expect(find.text('Reload'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .enabled,
      isFalse,
    );
    await tester.tap(find.text('Reload'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    expect(find.text('Local'), findsOneWidget);
    await tester.tap(find.text('Reload'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reload').last);
    await tester.pumpAndSettle();
    expect(find.text('External'), findsOneWidget);
    expect(find.text('Local'), findsNothing);
    expect(find.text('Reload'), findsNothing);
  });

  testWidgets('new external values replace a clean draft without a prompt', (
    tester,
  ) async {
    await showSettings(tester, RingConfig(layers: [], radius: 75));
    expect(find.text('75 px'), findsOneWidget);
    await showSettings(tester, RingConfig(layers: [], radius: 88));
    expect(find.text('88 px'), findsOneWidget);
    expect(find.text('Reload'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .enabled,
      isFalse,
    );
  });

  testWidgets('opening config.json keeps the unsaved draft in Settings', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          config: AsyncData(RingConfig(layers: [], outerRadius: 200)),
          onOpenConfig: () async {
            opened++;
          },
          onSave: (_) async => fail('Unexpected save'),
          onClose: () => fail('Unexpected close'),
        ),
      ),
    );
    await tester.tap(find.byType(Slider).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open config.json'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .enabled,
      isTrue,
    );
  });

  testWidgets('the file button remains usable after a load or launch failure', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          config: AsyncError(
            const FormatException('Invalid'),
            StackTrace.empty,
          ),
          onOpenConfig: () async {
            if (++attempts == 1) throw const FileSystemException();
          },
          onSave: (_) async => fail('Unexpected save'),
          onClose: () => fail('Unexpected close'),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Open config.json'));
    await tester.pumpAndSettle();
    expect(find.text('Could not open config.json'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open config.json'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('cancel discards changes and save sends only edited fields', (
    tester,
  ) async {
    Map<String, double>? saved;
    var closed = false;
    Future<void> open() async {
      await tester.pumpWidget(
        MaterialApp(
          home: SettingsScreen(
            onOpenConfig: () async {},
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
    await tester.tap(find.text('Cancel'));
    expect(closed, isTrue);
    expect(saved, isNull);
    closed = false;
    await open();
    await tester.tap(find.text('Save'));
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

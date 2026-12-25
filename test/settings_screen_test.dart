import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:elite_ring/data/settings_repository.dart';
import 'package:elite_ring/l10n/strings.dart';
import 'package:elite_ring/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> showSettings(
    WidgetTester tester,
    RingConfig config, {
    Future<RingConfig> Function(SettingsDraft)? onSave,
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

  testWidgets('reset shortcut changes only the draft', (tester) async {
    final config = RingConfig(layers: [], activationKeys: [162, 5]);
    await showSettings(tester, config);
    expect(find.text('Left Ctrl + Mouse 4'), findsOneWidget);
    await tester.tap(find.text('Reset shortcut'));
    await tester.pumpAndSettle();
    expect(find.text('Mouse 5'), findsOneWidget);
    expect(config.activationKeys, [162, 5]);
  });

  testWidgets('window placement is shared and staged until save', (
    tester,
  ) async {
    final config = RingConfig(layers: []);
    SettingsDraft? saved;
    await showSettings(
      tester,
      config,
      onSave: (draft) async {
        saved = draft;
        return config;
      },
    );
    final placement = find.text("Move windows to the cursor's monitor");
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(placement);
    await tester.pumpAndSettle();
    expect(config.moveToCursorMonitor, isTrue);
    expect(saved, isNull);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved!.moveToCursorMonitor, isFalse);
  });

  test('uses English for unsupported locales and honors explicit Japanese', () {
    const system = Locale('fr', 'FR');
    expect(displayLocale(AppLanguage.system, system), const Locale('en'));
    expect(displayLocale(AppLanguage.ja, system), const Locale('ja'));
  });

  testWidgets('Japanese system UI switches to English on Apply', (
    tester,
  ) async {
    var config = RingConfig(layers: []);
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, rebuild) {
          return MaterialApp(
            locale: displayLocale(config.language, const Locale('ja', 'JP')),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: SettingsScreen(
              config: AsyncData(config),
              onOpenConfig: () async {},
              onClose: () {},
              onSave: (draft) async {
                rebuild(
                  () =>
                      config = RingConfig(layers: [], language: draft.language),
                );
                return config;
              },
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('アクション'), findsOneWidget);
    expect(find.text('リング表示キー'), findsOneWidget);
    final language = find.text('システム設定に従う');
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('すべてのアプリアクションに適用'), findsNothing);
    await tester.tap(language);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(config.language, AppLanguage.system);
    await tester.tap(find.text('適用'));
    await tester.pumpAndSettle();
    expect(config.language, AppLanguage.en);
    expect(find.text('Actions'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('Record shortcut'), findsOneWidget);
  });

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

  bool canApply(WidgetTester tester) => tester
      .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Apply'))
      .enabled;

  testWidgets('Apply keeps the active layer and starts a clean edit session', (
    tester,
  ) async {
    final live = ValueNotifier(configWithAction('First'));
    addTearDown(live.dispose);
    var closed = false;
    final writes = <SettingsDraft>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: live,
          builder: (context, config, _) => SettingsScreen(
            config: AsyncData(config),
            onOpenConfig: () async {},
            onClose: () => closed = true,
            onSave: (draft) async {
              writes.add(draft);
              final label = draft.actions(ModifierKey.alt).single.label;
              live.value = configWithAction(label);
              return live.value;
            },
          ),
        ),
      ),
    );
    await openAlt(tester);
    expect(canApply(tester), isFalse);

    Future<void> rename(String from, String to) async {
      await tester.tap(find.text(from));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), to);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(canApply(tester), isTrue);
    }

    await rename('First', 'Second');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(closed, isFalse);
    expect(find.text('Second'), findsOneWidget);
    expect(canApply(tester), isFalse);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .enabled,
      isFalse,
    );
    final applied = live.value;
    await rename('Second', 'Third');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(writes, hasLength(2));
    expect(writes.last.original, same(applied));
    expect(closed, isFalse);
    await rename('Third', 'Discard');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(writes, hasLength(2));
    expect(
      live.value.actionsForModifier(ModifierKey.alt).single.label,
      'Third',
    );
  });

  testWidgets('Apply blocks duplicate writes and allows retry after failure', (
    tester,
  ) async {
    final pending = Completer<RingConfig>();
    final initial = RingConfig(layers: [], outerRadius: 200);
    final writes = <SettingsDraft>[];
    await showSettings(
      tester,
      initial,
      onSave: (draft) async {
        writes.add(draft);
        if (writes.length == 1) return pending.future;
        return RingConfig(
          layers: [],
          radius: draft.layout['radius'],
          outerRadius: 200,
        );
      },
    );
    await tester.tap(find.byType(Slider).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pump();
    expect(canApply(tester), isFalse);
    await tester.tap(find.text('Save'));
    expect(writes, hasLength(1));
    pending.completeError(const FormatException('Conflict'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save'), findsOneWidget);
    expect(canApply(tester), isTrue);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(writes.last, same(writes.first));
    expect(writes, hasLength(2));
    expect(canApply(tester), isFalse);
    expect(find.textContaining('Could not save'), findsNothing);
  });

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
    await showSettings(
      tester,
      updated,
      onSave: (draft) async {
        saved = draft;
        return updated;
      },
    );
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
    expect(canApply(tester), isFalse);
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
              return changes.original;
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
    final applied = await repo.save(draft);
    expect(
      applied,
      same(container.read(configRepositoryProvider).requireValue),
    );
    expect(jsonDecode(await file.readAsString()), {...data, 'radius': 125});
    await repo.save(SettingsDraft(applied)..setDimension('iconSize', 48));
    expect(jsonDecode(await file.readAsString()), {
      ...data,
      'radius': 125,
      'iconSize': 48,
    });
    await repo.loadSettings();
    expect(container.read(configRepositoryProvider).requireValue.radius, 125);
  });
}

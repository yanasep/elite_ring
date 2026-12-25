import 'dart:convert';
import 'dart:io';

import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:elite_ring/data/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late File file;
  late ProviderContainer container;
  late ConfigRepository repo;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('elite_ring_draft');
    addTearDown(() => dir.delete(recursive: true));
    file = File('${dir.path}/config.json');
    container = ProviderContainer(
      overrides: [
        configRepositoryProvider.overrideWith(
          () => ConfigRepository(file: file),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<SettingsDraft> open([Map<String, dynamic>? initial]) async {
    if (initial != null) await file.writeAsString(jsonEncode(initial));
    final config = await container.read(configRepositoryProvider.future);
    repo = container.read(configRepositoryProvider.notifier);
    return SettingsDraft(config);
  }

  ActionConfig action(String label, [CommandConfig? command]) => ActionConfig(
    label: label,
    iconCodeOrPath: '59530',
    isColorIcon: true,
    command: command ?? const AppCommandConfig(targetExe: 'program.exe'),
  );

  test('language defaults to system and survives save and reload', () async {
    var draft = await open();
    expect(draft.language, AppLanguage.system);
    for (final language in [
      AppLanguage.ja,
      AppLanguage.en,
      AppLanguage.system,
    ]) {
      draft.language = language;
      expect(draft.hasChanges, isTrue);
      await repo.save(draft);
      await repo.loadSettings();
      draft = SettingsDraft(
        container.read(configRepositoryProvider).requireValue,
      );
      expect(draft.language, language);
      expect(draft.hasChanges, isFalse);
    }
    draft.language = AppLanguage.en;
    expect(
      draft.rebase(RingConfig(layers: [], language: AppLanguage.ja)),
      isNull,
    );
  });

  test(
    'activation shortcut round trips and detects concurrent edits',
    () async {
      final draft = await open();
      expect(draft.activationKeys, [6]);
      draft.activationKeys = [162, 5];
      expect(
        draft.rebase(RingConfig(layers: [], activationKeys: [65])),
        isNull,
      );
      expect(draft.rebase(RingConfig(layers: []))!.activationKeys, [162, 5]);
      await repo.save(draft);
      await repo.loadSettings();
      expect(
        container.read(configRepositoryProvider).requireValue.activationKeys,
        [162, 5],
      );
    },
  );

  test('window placement defaults on and persists across reloads', () async {
    final draft = await open();
    expect(draft.moveToCursorMonitor, isTrue);
    draft.moveToCursorMonitor = false;
    expect(draft.hasChanges, isTrue);
    expect(draft.rebase(RingConfig(layers: []))!.moveToCursorMonitor, isFalse);
    await repo.save(draft);
    await repo.loadSettings();
    final saved = container.read(configRepositoryProvider).requireValue;
    expect(saved.moveToCursorMonitor, isFalse);
    expect(saved.source['moveToCursorMonitor'], isFalse);
    final reset = SettingsDraft(saved)..moveToCursorMonitor = true;
    expect((await repo.save(reset)).moveToCursorMonitor, isTrue);
  });

  test('invalid shortcuts cannot be installed', () {
    for (final value in [
      [],
      [1],
      [2],
      [4],
      [256],
      [5, 5],
      ['A'],
    ]) {
      expect(() => RingConfig.parseKeys(value), throwsFormatException);
    }
  });

  test('undoing a first addition leaves modifier fallback unchanged', () async {
    final draft = await open();
    draft.put(ModifierKey.alt, action('Temporary'));
    expect(draft.usesInitialDistance, isTrue);
    draft.remove(ModifierKey.alt, 0);
    expect(draft.hasChanges, isFalse);
    expect(draft.hasLayer(ModifierKey.alt), isFalse);
    expect(draft.usesInitialDistance, isFalse);
  });

  test(
    'restoring dimensions and the right-click command clears changes',
    () async {
      final draft = await open({
        'radius': 75,
        'secondaryButtonCommand': {'type': 'app', 'exe': 'app.exe'},
      });
      draft.setDimension('radius', 100);
      expect(draft.hasChanges, isTrue);
      draft.setDimension('radius', 75);
      draft.secondaryCommand = const AppCommandConfig(targetExe: 'app.exe');
      expect(draft.hasChanges, isFalse);
    },
  );

  test(
    'moving across layers retains metadata after editing and resetting the source',
    () async {
      final custom = {
        'label': 'Future',
        'command': {
          'type': 'custom',
          'options': [1, 2],
        },
        'extra': 'opaque',
      };
      final draft = await open({
        'outerRadius': 300,
        'layers': [
          {
            'actions': [
              {'label': 'First'},
            ],
          },
          {
            'modifierKey': 'ctrl',
            'actions': [
              custom,
              {
                'label': 'Old',
                'extra': 1,
                'command': {'type': 'app', 'exe': 'old.exe', 'custom': true},
              },
            ],
          },
        ],
      });
      draft.moveToLayer(ModifierKey.control, 0, ModifierKey.shift);
      draft.moveToLayer(ModifierKey.shift, 0, null);
      draft.moveToLayer(ModifierKey.control, 0, null);
      draft.put(null, action('Edited'), index: 2);
      draft.resetLayer(ModifierKey.control);
      await repo.save(draft);
      final data = jsonDecode(await file.readAsString());
      final actions = data['layers'].single['actions'] as List;
      expect(actions.first, {'label': 'First'});
      expect(actions[1], custom);
      expect(actions.last['label'], 'Edited');
      expect(actions.last['extra'], 1);
      expect(actions.last['command']['custom'], isTrue);
      expect(actions.last['command']['exe'], 'program.exe');
    },
  );

  for (final index in [0, 1]) {
    test('a move rejects an external edit to layer $index', () async {
      final layers = [
        {
          'actions': [
            {'label': 'A'},
          ],
        },
        {
          'modifierKey': 'alt',
          'actions': [
            {'label': 'B'},
          ],
        },
      ];
      final data = {'outerRadius': 300, 'layers': layers};
      final draft = await open(data);
      draft.moveToLayer(null, 0, ModifierKey.alt);
      layers[index]['actions'] = [
        {'label': 'External'},
      ];
      await file.writeAsString(jsonEncode(data));
      await expectLater(repo.save(draft), throwsFormatException);
      expect(jsonDecode(await file.readAsString()), data);
    });
  }

  test('a stale draft cannot overwrite a reloaded configuration', () async {
    final draft = await open();
    draft.put(null, action('Old'));
    await repo.loadSettings();
    await expectLater(repo.save(draft), throwsFormatException);
    expect(await file.exists(), isFalse);
  });

  test('clearing an existing layer keeps it distinct from fallback', () async {
    final draft = await open({
      'layers': [
        {
          'actions': [
            {'label': 'Regular'},
          ],
        },
        {
          'modifierKey': 'alt',
          'actions': [
            {'label': 'Alt'},
          ],
        },
      ],
    });
    draft.remove(ModifierKey.alt, 0);
    await repo.save(draft);
    final after = container.read(configRepositoryProvider).requireValue;
    expect(after.actionsForModifier(ModifierKey.alt), isEmpty);
    expect(after.actions.single.label, 'Regular');
  });

  test(
    'creates a selectable ring and restores typed commands on reload',
    () async {
      final draft = await open();
      draft.put(
        null,
        action(
          'Terminal',
          const AppCommandConfig(
            targetExe: 'WindowsTerminal.exe',
            runTargetType: RunTargetType.command,
            runTarget: 'wt',
          ),
        ),
      );
      draft.put(
        ModifierKey.control,
        action(
          'App',
          const AppCommandConfig(
            runTargetType: RunTargetType.appId,
            runTarget: 'Package!App',
            targetClass: 'MyClass',
            excludeClasses: ['Class'],
            excludeExes: ['other.exe'],
          ),
        ),
      );
      draft.secondaryCommand = const AppCommandConfig(
        runTargetType: RunTargetType.exe,
        runTarget: r'{homeDir}\tool.exe',
      );
      expect(draft.original.layers, isEmpty);
      await repo.save(draft);
      expect(
        container
            .read(configRepositoryProvider)
            .requireValue
            .actions
            .single
            .label,
        'Terminal',
      );
      await repo.loadSettings();
      final loaded = container.read(configRepositoryProvider).requireValue;
      expect(loaded.outerRadius, 180);
      expect(loaded.actions.single.isColorIcon, isTrue);
      expect(
        (loaded.actions.single.command as AppCommandConfig).runTarget,
        'wt',
      );
      final app =
          loaded.actionsForModifier(ModifierKey.control).single.command
              as AppCommandConfig;
      expect(app.runTargetType, RunTargetType.appId);
      expect(app.targetClass, 'MyClass');
      expect(app.excludeExes, ['other.exe']);
      expect(app.excludeClasses, ['Class']);
      expect(
        (loaded.secondaryButtonCommand as AppCommandConfig).runTarget,
        r'{homeDir}\tool.exe',
      );
      expect(await File('${file.path}.tmp').exists(), isFalse);
    },
  );

  test(
    'edits follow moved slots and leave unrelated external changes intact',
    () async {
      final unknown = {
        'label': 'Opaque',
        'command': {
          'type': 'future',
          'options': [1, 2],
        },
      };
      final original = {
        'outerRadius': 180,
        'layers': [
          {
            'modifierKey': 'ctrl',
            'customLayer': 9,
            'actions': [
              unknown,
              {
                'label': 'Original',
                'customAction': 'keep',
                'command': {
                  'type': 'app',
                  'exe': 'old.exe',
                  'customCommand': 'keep',
                  'run_target_type': 'EXE',
                  'run_target': 'old.exe',
                  'forceShowSelector': true,
                  'excludeClasses': ['Class'],
                },
              },
              {'label': 'Remove'},
            ],
          },
        ],
        'secondaryButtonCommand': {'type': 'app', 'exe': 'one', 'extra': 7},
      };
      final draft = await open(original);
      draft.move(ModifierKey.control, 1, 0);
      draft.remove(ModifierKey.control, 2);
      draft.put(ModifierKey.control, action('Edited'), index: 0);
      draft.secondaryCommand = const AppCommandConfig(targetClass: 'NewClass');
      draft.layout['iconSize'] = 64;
      await file.writeAsString(jsonEncode({...original, 'extra': 22}));
      await repo.save(draft);
      final result = jsonDecode(await file.readAsString());
      expect(result['extra'], 22);
      expect(result['iconSize'], 64);
      final layer = result['layers'].single;
      expect(layer['modifierKey'], 'ctrl');
      expect(layer['customLayer'], 9);
      expect(layer['actions'], [
        {
          'label': 'Edited',
          'icon': '59530',
          'isColorIcon': true,
          'customAction': 'keep',
          'command': {
            'type': 'app',
            'exe': 'program.exe',
            'customCommand': 'keep',
            'forceShowSelector': false,
            'excludeClasses': [],
          },
        },
        unknown,
      ]);
      expect(result['secondaryButtonCommand'], {
        'type': 'app',
        'class': 'NewClass',
        'extra': 7,
      });
    },
  );

  test(
    'removing a modifier restores fallback, clearing right click removes its command',
    () async {
      final draft = await open({
        'layers': [
          {
            'actions': [
              {'label': 'Default'},
            ],
          },
          {
            'modifierKey': 'win',
            'actions': [
              {'label': 'Override'},
            ],
          },
        ],
        'secondaryButtonCommand': {'type': 'app', 'exe': 'test.exe'},
      });
      draft.resetLayer(ModifierKey.meta);
      draft.secondaryCommand = null;
      await repo.save(draft);
      final config = container.read(configRepositoryProvider).requireValue;
      expect(config.modifierKeys, isEmpty);
      expect(
        config.actionsForModifier(ModifierKey.meta).single.label,
        'Default',
      );
      expect(config.secondaryButtonCommand, isNull);
      expect(
        jsonDecode(await file.readAsString()),
        isNot(contains('secondaryButtonCommand')),
      );
    },
  );

  test('refuses to overwrite concurrent edits to the same layer', () async {
    final draft = await open({
      'layers': [
        {
          'actions': [
            {'label': 'Initial'},
          ],
        },
      ],
    });
    draft.put(null, action('Replacement'), index: 0);
    const changed = '{"layers":[{"actions":[{"label":"External"}]}]}';
    await file.writeAsString(changed);
    await expectLater(repo.save(draft), throwsFormatException);
    expect(await file.readAsString(), changed);
    expect(
      container
          .read(configRepositoryProvider)
          .requireValue
          .actions
          .single
          .label,
      'Initial',
    );
  });
}

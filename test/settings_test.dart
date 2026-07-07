import 'package:elite_ring/data/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('RingConfig keeps the existing default geometry', () {
    final config = RingConfig(layers: []);

    expect(config.radius, 100);
    expect(config.innerRadius, 10);
    expect(config.outerRadius, 10);
    expect(config.iconSize, 56);
  });

  test('CommandConfig parses app commands into typed values', () {
    final command = CommandConfig.fromJson({
      'type': 'app',
      'class': 'Chrome_WidgetWin_1',
      'exe': r'C:\Program Files\Google\Chrome\Application\chrome.exe',
      'excludeClasses': ['Shell_TrayWnd'],
      'excludeExes': ['Code.exe'],
      'forceShowSelector': true,
      'run_target': r'C:\Program Files\Google\Chrome\Application\chrome.exe',
    });

    expect(command, isA<AppCommandConfig>());

    final appCommand = command as AppCommandConfig;
    expect(appCommand.targetClass, 'Chrome_WidgetWin_1');
    expect(appCommand.targetExe, endsWith('chrome.exe'));
    expect(appCommand.excludeClasses, ['Shell_TrayWnd']);
    expect(appCommand.excludeExes, ['Code.exe']);
    expect(appCommand.forceShowSelector, isTrue);
    expect(appCommand.runTarget, endsWith('chrome.exe'));
  });

  test('RingConfig selects actions by modifier key', () {
    final defaultAction = ActionConfig(
      iconCodeOrPath: '1',
      label: 'Default',
      command: const UnknownCommandConfig(type: null, values: {}),
      isColorIcon: false,
    );
    final altAction = ActionConfig(
      iconCodeOrPath: '2',
      label: 'Alt',
      command: const UnknownCommandConfig(type: null, values: {}),
      isColorIcon: false,
    );

    final config = RingConfig(
      layers: [
        ActionLayerConfig(modifierKey: null, actions: [defaultAction]),
        ActionLayerConfig(modifierKey: ModifierKey.alt, actions: [altAction]),
      ],
    );

    expect(config.actionsForModifier(null), [defaultAction]);
    expect(config.actionsForModifier(ModifierKey.alt), [altAction]);
    expect(config.actionsForModifier(ModifierKey.shift), [defaultAction]);
  });

  test('ActionLayerConfig parses grouped actions', () {
    final layer = ActionLayerConfig.fromJson({
      'modifierKey': 'alt',
      'actions': [
        {
          'icon': '1',
          'label': 'Browser',
          'command': {'type': 'app', 'exe': 'chrome.exe'},
        },
      ],
    });

    expect(layer.modifierKey, ModifierKey.alt);
    expect(layer.actions, hasLength(1));
    expect(layer.actions.single.label, 'Browser');
    expect(layer.actions.single.command, isA<AppCommandConfig>());
  });
}

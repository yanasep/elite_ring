import 'package:elite_ring/data/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('RingConfig keeps the existing default geometry', () {
    final config = RingConfig(actions: []);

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
}

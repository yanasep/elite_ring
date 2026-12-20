import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:elite_ring/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ActionConfig _action(String name) => ActionConfig(
  label: name,
  iconCodeOrPath: Icons.folder.codePoint.toString(),
  isColorIcon: false,
  command: AppCommandConfig(targetExe: '$name.exe'),
);

RingConfig _config() => RingConfig(
  outerRadius: 200,
  layers: [
    ActionLayerConfig(
      modifierKey: null,
      actions: [_action('One'), _action('Two')],
    ),
    ActionLayerConfig(
      modifierKey: ModifierKey.shift,
      actions: [_action('Three')],
    ),
  ],
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextField, label);

void main() {
  SettingsDraft? saved;
  late bool closed;

  Future<void> open(
    WidgetTester tester, {
    RingConfig? config,
    String tab = 'Actions',
  }) async {
    saved = null;
    closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          onOpenConfig: () async {},
          config: AsyncData(config ?? _config()),
          onClose: () => closed = true,
          onSave: (value) async {
            saved = value;
            return value.original;
          },
        ),
      ),
    );
    await _tap(tester, find.text(tab));
  }

  bool canSave(WidgetTester tester) => tester
      .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
      .enabled;

  Future<void> moveTo(WidgetTester tester, String destination) async {
    await _tap(tester, find.byTooltip('Move to layer').last);
    await _tap(tester, find.text(destination).last);
  }

  testWidgets('Save tracks real edits including a round trip to a new layer', (
    tester,
  ) async {
    await open(tester);
    expect(canSave(tester), isFalse);
    await _tap(tester, find.text('One'));
    await _tap(tester, find.text('Done'));
    expect(canSave(tester), isFalse);
    await _tap(tester, find.byTooltip('More actions').first);
    await _tap(tester, find.text('Move down'));
    expect(canSave(tester), isTrue);
    await _tap(tester, find.byTooltip('More actions').last);
    await _tap(tester, find.text('Move up'));
    expect(canSave(tester), isFalse);

    await moveTo(tester, 'Alt');
    expect(find.text('Two'), findsOneWidget);
    expect(find.text('One'), findsNothing);
    expect(canSave(tester), isTrue);
    await moveTo(tester, 'Default');
    expect(find.text('One'), findsOneWidget);
    expect(canSave(tester), isFalse);
    await _tap(tester, find.text('Alt'));
    expect(find.text('Using Default'), findsOneWidget);
    expect(saved, isNull);
  });

  testWidgets('moving reveals the appended action in a long destination list', (
    tester,
  ) async {
    final config = _config();
    config.layers.add(
      ActionLayerConfig(
        modifierKey: ModifierKey.alt,
        actions: List.generate(30, (i) => _action('Item $i')),
      ),
    );
    await open(tester, config: config);
    await moveTo(tester, 'Alt');
    expect(find.text('Two').hitTestable(), findsOneWidget);
    expect(config.actions, hasLength(2));
    await _tap(tester, find.text('Save'));
    expect(saved!.actions(null).single.label, 'One');
    expect(saved!.actions(ModifierKey.alt).last.label, 'Two');
    expect(saved!.actions(ModifierKey.alt), hasLength(31));
  });

  testWidgets('first action validates, previews and saves on an empty ring', (
    tester,
  ) async {
    await open(tester, config: RingConfig(layers: []));
    await _tap(tester, find.text('Add action'));
    await _tap(tester, find.text('Add'));
    expect(find.text('Enter a name.'), findsOneWidget);
    await tester.enterText(_field('Name'), 'Browser');
    await _tap(tester, find.text('Add'));
    expect(find.textContaining('Enter a target, executable'), findsOneWidget);
    await tester.enterText(_field('Target'), '{browserExe}');
    await tester.enterText(_field('Executable name'), '{browserExe}');
    await _tap(tester, find.byTooltip('Browser'));
    await _tap(tester, find.text('Add'));
    expect(saved, isNull);
    expect(find.text('Browser'), findsOneWidget);
    expect(find.textContaining('180 px'), findsNothing);
    await _tap(tester, find.text('Save'));
    expect(closed, isTrue);
    final action = saved!.actions(null).single;
    expect(action.label, 'Browser');
    expect(action.iconCodeOrPath, Icons.public.codePoint.toString());
    expect((action.command as AppCommandConfig).runTarget, '{browserExe}');
    expect(saved!.dimensions['outerRadius'], 180);
  });

  testWidgets('a narrow window with larger text can edit and cancel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester);
    await _tap(tester, find.text('One'));
    await tester.enterText(_field('Name'), 'Min');
    await _tap(tester, find.text('Done'));
    expect(find.text('Min'), findsOneWidget);
    await moveTo(tester, 'Win');
    expect(find.text('Win').hitTestable(), findsOneWidget);
    expect(find.text('Two').hitTestable(), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(saved, isNull);
  });

  testWidgets('dragging a handle changes the saved clockwise order', (
    tester,
  ) async {
    await open(tester);
    final handles = find.byIcon(Icons.drag_indicator);
    final distance =
        tester.getCenter(handles.last) - tester.getCenter(handles.first);
    await tester.timedDrag(
      handles.first,
      distance + const Offset(0, 8),
      const Duration(milliseconds: 650),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Two')).dy,
      lessThan(tester.getTopLeft(find.text('One')).dy),
    );
    await _tap(tester, find.text('Save'));
    expect(saved!.actions(null).map((a) => a.label), ['Two', 'One']);
  });

  testWidgets('editing the image keeps unsupported command data untouched', (
    tester,
  ) async {
    final command = CommandConfig.fromJson({'type': 'custom', 'payload': 123});
    await open(
      tester,
      config: RingConfig(
        outerRadius: 200,
        layers: [
          ActionLayerConfig(
            modifierKey: null,
            actions: [
              ActionConfig(
                label: 'Custom',
                iconCodeOrPath: '59530',
                isColorIcon: false,
                command: command,
              ),
            ],
          ),
        ],
      ),
    );
    await _tap(tester, find.text('Custom'));
    expect(find.textContaining('Read-only command: custom'), findsOneWidget);
    await tester.enterText(
      _field('Icon code or image path'),
      r'C:\images\custom.png',
    );
    await tester.pump();
    await _tap(tester, find.text('Original colors'));
    await _tap(tester, find.text('Done'));
    await _tap(tester, find.text('Save'));
    final action = saved!.actions(null).single;
    expect(action.command, same(command));
    expect(action.iconCodeOrPath, r'C:\images\custom.png');
    expect(action.isColorIcon, isTrue);
  });

  testWidgets('failed save keeps the edited order available for retry', (
    tester,
  ) async {
    var attempts = 0;
    saved = null;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          onOpenConfig: () async {},
          config: AsyncData(_config()),
          onClose: () {},
          onSave: (draft) async {
            if (++attempts == 1) throw const FormatException('Conflict');
            saved = draft;
            return draft.original;
          },
        ),
      ),
    );
    await _tap(tester, find.text('Actions'));
    await _tap(tester, find.byTooltip('More actions').first);
    await _tap(tester, find.text('Move down'));
    await _tap(tester, find.text('Save'));
    expect(find.textContaining('Could not save'), findsOneWidget);
    await _tap(tester, find.text('Save'));
    expect(saved!.actions(null).first.label, 'Two');
  });

  testWidgets('escape dismisses just the edit dialog', (tester) async {
    await open(tester);
    await _tap(tester, find.text('One'));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(closed, isFalse);
    expect(saved, isNull);
  });

  testWidgets(
    'edits via preview, moves and deletes without changing other layers',
    (tester) async {
      final config = _config();
      await open(tester, config: config);
      await _tap(tester, find.byTooltip('Two'));
      await tester.enterText(_field('Name'), 'Second');
      await _tap(tester, find.text('Auto').last);
      await _tap(tester, find.text('Command').last);
      await _tap(tester, find.text('Done'));
      expect(find.textContaining('Enter a target'), findsOneWidget);
      await tester.enterText(_field('Target'), 'wt');
      await _tap(tester, find.text('Window filters'));
      await _tap(tester, find.byType(Switch));
      await tester.enterText(
        _field('Excluded executables'),
        'foo.exe\n bar.exe ',
      );
      await tester.enterText(_field('Excluded classes'), 'TestClass');
      await _tap(tester, find.text('Done'));
      await _tap(tester, find.byTooltip('More actions').last);
      await _tap(tester, find.text('Move up'));
      expect(
        tester.getTopLeft(find.text('Second')).dy,
        lessThan(tester.getTopLeft(find.text('One')).dy),
      );
      await _tap(tester, find.byTooltip('More actions').last);
      await _tap(tester, find.text('Delete'));
      await _tap(tester, find.text('Delete'));
      expect(find.text('One'), findsNothing);
      expect(config.actions.first.label, 'One');
      await _tap(tester, find.text('Shift'));
      expect(find.text('Three'), findsOneWidget);
      await _tap(tester, find.text('Save'));
      final action = saved!.actions(null).single;
      expect(action.label, 'Second');
      final command = action.command as AppCommandConfig;
      expect(command.runTargetType, RunTargetType.command);
      expect(command.runTarget, 'wt');
      expect(command.forceShowSelector, isTrue);
      expect(command.excludeExes, ['foo.exe', 'bar.exe']);
      expect(command.excludeClasses, ['TestClass']);
      expect(saved!.actions(ModifierKey.shift).single.label, 'Three');
    },
  );

  testWidgets('overrides only the selected modifier and can restore fallback', (
    tester,
  ) async {
    await open(tester);
    await _tap(tester, find.text('Alt'));
    expect(find.text('Using Default'), findsOneWidget);
    await _tap(tester, find.text('Add action'));
    await tester.enterText(_field('Name'), 'Editor');
    await tester.enterText(_field('Window class'), 'EditorClass');
    await _tap(tester, find.text('Add'));
    await _tap(tester, find.text('Shift'));
    await _tap(tester, find.byTooltip('Use default'));
    await _tap(tester, find.text('Use default').last);
    await _tap(tester, find.text('Save'));
    expect(saved!.hasLayer(ModifierKey.shift), isFalse);
    expect(saved!.actions(null), hasLength(2));
    final editor = saved!.actions(ModifierKey.alt).single;
    expect((editor.command as AppCommandConfig).targetClass, 'EditorClass');
  });

  testWidgets('cancels dialog and then discards all staged actions', (
    tester,
  ) async {
    final config = _config();
    await open(tester, config: config);
    await _tap(tester, find.text('One'));
    await tester.enterText(_field('Name'), 'Discard');
    await _tap(tester, find.text('Cancel').last);
    expect(find.text('Discard'), findsNothing);
    await _tap(tester, find.byTooltip('More actions').first);
    await _tap(tester, find.text('Move down'));
    await _tap(tester, find.text('Cancel'));
    expect(closed, isTrue);
    expect(saved, isNull);
    expect(config.actions.map((e) => e.label), ['One', 'Two']);
  });

  testWidgets('a right-click command can be set without a ring', (
    tester,
  ) async {
    await open(
      tester,
      config: RingConfig(layers: []),
      tab: 'Right-click',
    );
    await _tap(tester, find.text('Set command'));
    await tester.enterText(_field('Target'), 'explorer');
    await _tap(tester, find.text('Done'));
    await _tap(tester, find.text('Save'));
    expect((saved!.secondaryCommand as AppCommandConfig).runTarget, 'explorer');
    expect(saved!.layout, isEmpty);
  });

  testWidgets(
    'disabling secondary command and changing layout are saved together',
    (tester) async {
      final config = RingConfig(
        layers: [],
        outerRadius: 220,
        secondaryButtonCommand: const AppCommandConfig(targetExe: 'one.exe'),
      );
      await open(tester, config: config, tab: 'Right-click');
      await _tap(tester, find.text('Unassign'));
      await _tap(tester, find.text('Remove'));
      await _tap(tester, find.text('Ring'));
      await _tap(tester, find.byType(Slider).first);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(saved!.secondaryCommand, isNull);
      expect(saved!.layout.keys, ['radius']);
    },
  );
}

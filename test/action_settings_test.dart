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
    String tab = 'アクション',
  }) async {
    saved = null;
    closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          config: AsyncData(config ?? _config()),
          onClose: () => closed = true,
          onSave: (value) async => saved = value,
        ),
      ),
    );
    await _tap(tester, find.text(tab));
  }

  testWidgets('first action validates, previews and saves on an empty ring', (
    tester,
  ) async {
    await open(tester, config: RingConfig(layers: []));
    await _tap(tester, find.text('アクションを追加'));
    await _tap(tester, find.text('追加'));
    expect(find.text('アクション名を入力してください。'), findsOneWidget);
    await tester.enterText(_field('アクション名'), 'Browser');
    await _tap(tester, find.text('追加'));
    expect(find.textContaining('いずれかを入力'), findsOneWidget);
    await tester.enterText(_field('起動先'), '{browserExe}');
    await tester.enterText(_field('実行ファイル名'), '{browserExe}');
    await _tap(tester, find.byTooltip('ブラウザ'));
    await _tap(tester, find.text('追加'));
    expect(saved, isNull);
    expect(find.text('Browser'), findsOneWidget);
    expect(find.textContaining('180 px'), findsOneWidget);
    await _tap(tester, find.text('保存'));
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
    await _tap(tester, find.byTooltip('編集').first);
    await tester.enterText(_field('アクション名'), 'Min');
    await _tap(tester, find.text('完了'));
    expect(find.text('Min'), findsOneWidget);
    await _tap(tester, find.text('キャンセル'));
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
    await _tap(tester, find.text('保存'));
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
    await _tap(tester, find.byTooltip('編集'));
    expect(find.textContaining('未対応のコマンド「custom」'), findsOneWidget);
    await tester.enterText(_field('アイコンコード / 画像パス'), r'C:\images\custom.png');
    await tester.pump();
    await _tap(tester, find.text('元の色で表示'));
    await _tap(tester, find.text('完了'));
    await _tap(tester, find.text('保存'));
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
          config: AsyncData(_config()),
          onClose: () {},
          onSave: (draft) async {
            if (++attempts == 1) throw const FormatException('Conflict');
            saved = draft;
          },
        ),
      ),
    );
    await _tap(tester, find.text('アクション'));
    await _tap(tester, find.byTooltip('下へ移動').first);
    await _tap(tester, find.text('保存'));
    expect(find.textContaining('保存できませんでした'), findsOneWidget);
    await _tap(tester, find.text('保存'));
    expect(saved!.actions(null).first.label, 'Two');
  });

  testWidgets('escape dismisses just the edit dialog', (tester) async {
    await open(tester);
    await _tap(tester, find.byTooltip('編集').first);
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
      await tester.enterText(_field('アクション名'), 'Second');
      await _tap(tester, find.text('自動').last);
      await _tap(tester, find.text('コマンド').last);
      await _tap(tester, find.text('完了'));
      expect(find.textContaining('起動先を入力'), findsOneWidget);
      await tester.enterText(_field('起動先'), 'wt');
      await _tap(tester, find.text('ウィンドウ選択の詳細'));
      await _tap(tester, find.byType(Switch));
      await tester.enterText(_field('除外する実行ファイル名'), 'foo.exe\n bar.exe ');
      await tester.enterText(_field('除外するクラス'), 'TestClass');
      await _tap(tester, find.text('完了'));
      await _tap(tester, find.byTooltip('上へ移動').last);
      expect(
        tester.getTopLeft(find.text('Second')).dy,
        lessThan(tester.getTopLeft(find.text('One')).dy),
      );
      await _tap(tester, find.byTooltip('削除').last);
      await _tap(tester, find.text('削除'));
      expect(find.text('One'), findsNothing);
      expect(config.actions.first.label, 'One');
      await _tap(tester, find.text('Shift'));
      expect(find.text('Three'), findsOneWidget);
      await _tap(tester, find.text('保存'));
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
    expect(find.text('通常レイヤーを使用中'), findsOneWidget);
    await _tap(tester, find.text('アクションを追加'));
    await tester.enterText(_field('アクション名'), 'Editor');
    await tester.enterText(_field('ウィンドウクラス'), 'EditorClass');
    await _tap(tester, find.text('追加'));
    await _tap(tester, find.text('Shift'));
    await _tap(tester, find.text('通常に戻す'));
    await _tap(tester, find.text('通常に戻す').last);
    await _tap(tester, find.text('保存'));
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
    await _tap(tester, find.byTooltip('編集').first);
    await tester.enterText(_field('アクション名'), 'Discard');
    await _tap(tester, find.text('キャンセル').last);
    expect(find.text('Discard'), findsNothing);
    await _tap(tester, find.byTooltip('下へ移動').first);
    await _tap(tester, find.text('キャンセル'));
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
      tab: '右クリック',
    );
    await _tap(tester, find.text('コマンドを設定'));
    await tester.enterText(_field('起動先'), 'explorer');
    await _tap(tester, find.text('完了'));
    await _tap(tester, find.text('保存'));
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
      await open(tester, config: config, tab: '右クリック');
      await _tap(tester, find.text('割り当てを解除'));
      await _tap(tester, find.text('解除'));
      await _tap(tester, find.text('リング'));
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

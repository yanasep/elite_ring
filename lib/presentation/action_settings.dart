import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:elite_ring/presentation/action_editor.dart';
import 'package:elite_ring/presentation/action_icon.dart';
import 'package:elite_ring/presentation/ring_preview.dart';
import 'package:flutter/material.dart';

/// Edits the clockwise list of actions for one modifier at a time.
class ActionSettings extends StatefulWidget {
  /// All edits remain in [draft] until the parent saves.
  const ActionSettings({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  /// The settings session shared across tabs.
  final SettingsDraft draft;

  /// Updates the save button and status message.
  final VoidCallback onChanged;

  @override
  State<ActionSettings> createState() => _ActionSettingsState();
}

class _ActionSettingsState extends State<ActionSettings> {
  static const _layers = {
    null: '通常',
    ModifierKey.alt: 'Alt',
    ModifierKey.control: 'Ctrl',
    ModifierKey.shift: 'Shift',
    ModifierKey.meta: 'Win',
  };

  ModifierKey? _key;
  int? _highlight;
  SettingsDraft get _draft => widget.draft;

  Future<void> _edit([int? index]) async {
    final action = await editAction(
      context,
      index == null ? null : _draft.actions(_key)[index],
    );
    if (!mounted || action == null) return;
    _draft.put(_key, action, index: index);
    _highlight = index ?? _draft.actions(_key).length - 1;
    widget.onChanged();
  }

  Future<void> _remove(int index) async {
    final label = _draft.actions(_key)[index].label;
    if (!await _confirm(context, '「$label」を削除しますか？', '削除') || !mounted) return;
    _draft.remove(_key, index);
    _highlight = null;
    widget.onChanged();
  }

  Future<void> _reset(ModifierKey key) async {
    final ok = await _confirm(
      context,
      '${_layers[key]} の専用レイヤーを削除し、通常のアクションを使いますか？',
      '通常に戻す',
    );
    if (!ok || !mounted) return;
    _draft.resetLayer(key);
    _highlight = null;
    widget.onChanged();
  }

  void _move(int from, int to) {
    _draft.move(_key, from, to);
    _highlight = to;
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final actions = _draft.actions(_key);
    final fallback = _key != null && !_draft.hasLayer(_key);
    final visible = fallback ? _draft.actions(null) : actions;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 6,
                    children: [
                      for (final entry in _layers.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: _key == entry.key,
                          showCheckmark: false,
                          onSelected: (_) => setState(() {
                            _key = entry.key;
                            _highlight = null;
                          }),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.tonalIcon(
                onPressed: () => _edit(),
                icon: const Icon(Icons.add),
                label: const Text('アクションを追加'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final list = Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            fallback
                                ? '通常レイヤーを使用中'
                                : '上から時計回り  ·  ${actions.length} 件',
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        if (_key case final key? when !fallback)
                          TextButton(
                            onPressed: () => _reset(key),
                            child: const Text('通常に戻す'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: actions.isEmpty
                          ? Center(
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.add_circle_outline,
                                      size: 36,
                                      color: theme.colorScheme.primary,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      fallback
                                          ? '追加すると ${_layers[_key]} 専用のリングになります。\n通常のアクションは変更されません。'
                                          : '「アクションを追加」から登録できます。',
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ReorderableListView.builder(
                              key: ValueKey(_key),
                              buildDefaultDragHandles: false,
                              onReorderItem: _move,
                              itemCount: actions.length,
                              itemBuilder: (context, i) => _ActionRow(
                                key: ObjectKey(actions[i]),
                                action: actions[i],
                                index: i,
                                highlighted: _highlight == i,
                                onHover: (hovering) => setState(
                                  () => _highlight = hovering ? i : null,
                                ),
                                onEdit: () => _edit(i),
                                onRemove: () => _remove(i),
                                onUp: i == 0 ? null : () => _move(i, i - 1),
                                onDown: i == actions.length - 1
                                    ? null
                                    : () => _move(i, i + 1),
                              ),
                            ),
                    ),
                  ],
                );
                if (box.maxWidth < 660) return list;
                return Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: RingPreview(
                        dimensions: _draft.dimensions,
                        actions: visible,
                        highlight: _highlight,
                        onEdit: fallback ? null : _edit,
                        caption: fallback
                            ? '通常レイヤーのプレビュー'
                            : actions.isEmpty
                            ? '未登録'
                            : 'アイコンをクリックして編集',
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(flex: 6, child: list),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    super.key,
    required this.action,
    required this.index,
    required this.highlighted,
    required this.onHover,
    required this.onEdit,
    required this.onRemove,
    required this.onUp,
    required this.onDown,
  });

  final ActionConfig action;
  final int index;
  final bool highlighted;
  final ValueChanged<bool> onHover;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final VoidCallback? onUp;
  final VoidCallback? onDown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: highlighted
            ? theme.colorScheme.secondaryContainer
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onEdit,
          onHover: onHover,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: const MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: Icon(Icons.drag_indicator),
                  ),
                ),
                const SizedBox(width: 6),
                CircleAvatar(
                  radius: 18,
                  backgroundColor: theme.colorScheme.primary,
                  child: ActionIcon(
                    source: action.iconCodeOrPath,
                    size: 20,
                    keepColor: action.isColorIcon,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        action.label.isEmpty ? '名前なし' : action.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        _summary(action.command),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '上へ移動',
                  onPressed: onUp,
                  icon: const Icon(Icons.keyboard_arrow_up),
                ),
                IconButton(
                  tooltip: '下へ移動',
                  onPressed: onDown,
                  icon: const Icon(Icons.keyboard_arrow_down),
                ),
                IconButton(
                  tooltip: '編集',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
                IconButton(
                  tooltip: '削除',
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Edits the secondary mouse command shared by all ring layers.
class SecondarySettings extends StatelessWidget {
  /// Edits are staged in [draft] just like normal actions.
  const SecondarySettings({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  /// Pending configuration.
  final SettingsDraft draft;

  /// Updates the parent after editing or disabling the command.
  final VoidCallback onChanged;

  Future<void> _edit(BuildContext context) async {
    final result = await editSecondaryCommand(context, draft.secondaryCommand);
    if (result == null || !context.mounted) return;
    draft.secondaryCommand = result;
    onChanged();
  }

  Future<void> _remove(BuildContext context) async {
    if (!await _confirm(context, '右クリックの割り当てを解除しますか？', '解除') ||
        !context.mounted) {
      return;
    }
    draft.secondaryCommand = null;
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final command = draft.secondaryCommand;
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.mouse_outlined,
              size: 36,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text('リング表示中の右クリック', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('すべてのレイヤーで共通のコマンドを実行します。'),
            const SizedBox(height: 24),
            SelectableText(command == null ? '未設定' : _summary(command)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                if (command != null)
                  TextButton(
                    onPressed: () => _remove(context),
                    child: const Text('割り当てを解除'),
                  ),
                if (command is! UnknownCommandConfig || command.type.isEmpty)
                  FilledButton.tonalIcon(
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(command == null ? 'コマンドを設定' : 'コマンドを編集'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _summary(CommandConfig command) => switch (command) {
  AppCommandConfig app =>
    app.targetExe ?? app.targetClass ?? app.runTarget ?? 'ウィンドウ一覧',
  UnknownCommandConfig unknown => '未対応のコマンド：${unknown.type}',
};

Future<bool> _confirm(
  BuildContext context,
  String message,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

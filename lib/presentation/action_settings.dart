import 'package:elite_ring/l10n/strings.dart';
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

  /// Updates the save button.
  final VoidCallback onChanged;

  @override
  State<ActionSettings> createState() => _ActionSettingsState();
}

class _ActionSettingsState extends State<ActionSettings> {
  Map<ModifierKey?, String> get _layers => {
    null: context.strings.defaultLayer,
    ModifierKey.alt: 'Alt',
    ModifierKey.control: 'Ctrl',
    ModifierKey.shift: 'Shift',
    ModifierKey.meta: 'Win',
  };

  final _scroll = ScrollController();
  final _layerKeys = {
    for (final key in [null, ...ModifierKey.values]) key: GlobalKey(),
  };
  ModifierKey? _key;
  int? _highlight;
  SettingsDraft get _draft => widget.draft;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _revealLast() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final chip = _layerKeys[_key]?.currentContext;
      if (chip != null) Scrollable.ensureVisible(chip, alignment: .5);
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  void _moveToLayer(int index, ModifierKey? destination) {
    _draft.moveToLayer(_key, index, destination);
    _key = destination;
    _highlight = _draft.actions(_key).length - 1;
    widget.onChanged();
    _revealLast();
  }

  Future<void> _edit([int? index]) async {
    final action = await editAction(
      context,
      index == null ? null : _draft.actions(_key)[index],
    );
    if (!mounted || action == null) return;
    _draft.put(_key, action, index: index);
    if (index == null) _revealLast();
    _highlight = index ?? _draft.actions(_key).length - 1;
    widget.onChanged();
  }

  Future<void> _remove(int index) async {
    final label = _draft.actions(_key)[index].label;
    if (!await _confirm(
          context,
          context.strings.deleteAction(label),
          context.strings.delete,
        ) ||
        !mounted) {
      return;
    }
    _draft.remove(_key, index);
    _highlight = null;
    widget.onChanged();
  }

  Future<void> _reset(ModifierKey key) async {
    final ok = await _confirm(
      context,
      context.strings.removeLayer(_layers[key]!),
      context.strings.useDefault,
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
                          key: _layerKeys[entry.key],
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
              if (_key case final key? when !fallback)
                IconButton(
                  tooltip: context.strings.useDefault,
                  onPressed: () => _reset(key),
                  icon: const Icon(Icons.restore),
                ),
              FilledButton.tonalIcon(
                onPressed: () => _edit(),
                icon: const Icon(Icons.add),
                label: Text(context.strings.addAction),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final list = actions.isEmpty
                    ? Center(
                        child: fallback
                            ? TextButton.icon(
                                icon: const Icon(Icons.link),
                                label: Text(context.strings.usingDefault),
                                onPressed: () => setState(() => _key = null),
                              )
                            : IconButton.filledTonal(
                                tooltip: context.strings.addAction,
                                onPressed: () => _edit(),
                                icon: const Icon(Icons.add),
                              ),
                      )
                    : ReorderableListView.builder(
                        key: ValueKey(_key),
                        scrollController: _scroll,
                        buildDefaultDragHandles: false,
                        onReorderItem: _move,
                        itemCount: actions.length,
                        itemBuilder: (context, i) => _ActionRow(
                          key: ObjectKey(actions[i]),
                          action: actions[i],
                          index: i,
                          highlighted: _highlight == i,
                          onHover: (hovering) {
                            if (hovering || _highlight == i) {
                              setState(() => _highlight = hovering ? i : null);
                            }
                          },
                          onEdit: () => _edit(i),
                          onRemove: () => _remove(i),
                          destinations: _layers.entries.where(
                            (e) => e.key != _key,
                          ),
                          onMoveToLayer: (key) => _moveToLayer(i, key),
                          onUp: i == 0 ? null : () => _move(i, i - 1),
                          onDown: i == actions.length - 1
                              ? null
                              : () => _move(i, i + 1),
                        ),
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
    required this.destinations,
    required this.onMoveToLayer,
    required this.onUp,
    required this.onDown,
  });

  final ActionConfig action;
  final int index;
  final bool highlighted;
  final ValueChanged<bool> onHover;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final Iterable<MapEntry<ModifierKey?, String>> destinations;
  final ValueChanged<ModifierKey?> onMoveToLayer;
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
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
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
                  child: Text(
                    action.label.isEmpty
                        ? context.strings.untitled
                        : action.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                PopupMenuButton<MapEntry<ModifierKey?, String>>(
                  tooltip: context.strings.moveLayer,
                  icon: const Icon(Icons.layers_outlined, size: 20),
                  onSelected: (entry) => onMoveToLayer(entry.key),
                  itemBuilder: (_) => [
                    for (final entry in destinations)
                      PopupMenuItem(value: entry, child: Text(entry.value)),
                  ],
                ),
                PopupMenuButton<VoidCallback>(
                  tooltip: context.strings.more,
                  icon: const Icon(Icons.more_horiz),
                  onSelected: (callback) => callback(),
                  itemBuilder: (_) => [
                    for (final (label, icon, callback) in [
                      (context.strings.edit, Icons.edit_outlined, onEdit),
                      (context.strings.up, Icons.arrow_upward, onUp),
                      (context.strings.down, Icons.arrow_downward, onDown),
                      (context.strings.delete, Icons.delete_outline, onRemove),
                    ])
                      PopupMenuItem(
                        value: callback,
                        enabled: callback != null,
                        child: Row(
                          spacing: 12,
                          children: [Icon(icon, size: 18), Text(label)],
                        ),
                      ),
                  ],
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
    if (!await _confirm(
          context,
          context.strings.removeRight,
          context.strings.remove,
        ) ||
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
            if (command != null) ...[
              const SizedBox(height: 12),
              SelectableText(
                _summary(context, command),
                style: theme.textTheme.titleMedium,
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                if (command != null)
                  TextButton(
                    onPressed: () => _remove(context),
                    child: Text(context.strings.unassign),
                  ),
                if (command is! UnknownCommandConfig || command.type.isEmpty)
                  FilledButton.tonalIcon(
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(
                      command == null
                          ? context.strings.setCommand
                          : context.strings.editCommand,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _summary(BuildContext context, CommandConfig command) =>
    switch (command) {
      AppCommandConfig app =>
        app.targetExe ??
            app.targetClass ??
            app.runTarget ??
            context.strings.picker,
      UnknownCommandConfig unknown => context.strings.unsupportedCommand(
        unknown.type,
      ),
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
            child: Text(context.strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

import 'package:elite_ring/l10n/strings.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/presentation/action_icon.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:path/path.dart' as path;

/// Edits one ring slot without writing the configuration or running commands.
Future<ActionConfig?> editAction(BuildContext context, ActionConfig? action) =>
    showDialog<ActionConfig>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ActionEditor(action: action, command: action?.command),
    );

/// Edits the ring's right-click command using the same launch settings.
Future<AppCommandConfig?> editSecondaryCommand(
  BuildContext context,
  CommandConfig? command,
) => showDialog<AppCommandConfig>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _ActionEditor(secondary: true, command: command),
);

class _ActionEditor extends StatefulWidget {
  const _ActionEditor({this.action, this.command, this.secondary = false});

  final ActionConfig? action;
  final CommandConfig? command;
  final bool secondary;

  @override
  State<_ActionEditor> createState() => _ActionEditorState();
}

class _ActionEditorState extends State<_ActionEditor> {
  final _name = TextEditingController();
  final _icon = TextEditingController();
  final _exe = TextEditingController();
  final _target = TextEditingController();
  late bool _color;
  late bool _selector;
  late String _windowClass;
  late String _excludeClasses;
  late String _excludeExes;
  RunTargetType? _type;
  String? _error;

  bool get _unsupported =>
      widget.command is UnknownCommandConfig && widget.command!.type.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final action = widget.action;
    _name.text = action?.label ?? '';
    _icon.text = action?.iconCodeOrPath ?? Icons.apps.codePoint.toString();
    _color = action?.isColorIcon ?? false;
    final app = switch (widget.command) {
      AppCommandConfig command => command,
      _ => const AppCommandConfig(),
    };
    _exe.text = app.targetExe ?? '';
    _target.text = app.runTarget ?? '';
    _type = app.runTargetType;
    _windowClass = app.targetClass ?? '';
    _excludeClasses = app.excludeClasses.join('\n');
    _excludeExes = app.excludeExes.join('\n');
    _selector = app.forceShowSelector;
  }

  @override
  void dispose() {
    _name.dispose();
    _icon.dispose();
    _exe.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _browse({required bool image}) async {
    final images = XTypeGroup(
      label: context.strings.images,
      extensions: ['png', 'jpg', 'jpeg', 'webp', 'bmp', 'gif'],
    );
    final apps = XTypeGroup(
      label: context.strings.executable,
      extensions: ['exe'],
    );
    try {
      final file = await openFile(acceptedTypeGroups: [image ? images : apps]);
      if (!mounted || file == null) return;
      setState(() {
        _error = null;
        if (image) {
          _icon.text = file.path;
          _color = true;
        } else {
          _selectExecutable(file.path);
        }
      });
    } on Exception {
      if (mounted) setState(() => _error = context.strings.fileError);
    }
  }

  void _selectExecutable(String file) {
    final previous = path.windows.basename(_target.text.trim());
    final name = path.windows.basename(file);
    // Follow the new executable only for fields still at their suggested value.
    if (_exe.text.isEmpty ||
        _exe.text.toLowerCase() == previous.toLowerCase()) {
      _exe.text = name;
    }
    if (_name.text.isEmpty ||
        _name.text == path.windows.withoutExtension(previous)) {
      _name.text = path.windows.withoutExtension(name);
    }
    _type = RunTargetType.exe;
    _target.text = file;
  }

  AppCommandConfig _command() => AppCommandConfig(
    targetExe: _trim(_exe.text),
    targetClass: _trim(_windowClass),
    excludeClasses: _lines(_excludeClasses),
    excludeExes: _lines(_excludeExes),
    forceShowSelector: _selector,
    runTargetType: _type,
    runTarget: _trim(_target.text),
  );

  String? _validate(AppCommandConfig app) {
    if (!widget.secondary && _name.text.trim().isEmpty) {
      return context.strings.enterName;
    }
    if (!widget.secondary && _icon.text.trim().isEmpty) {
      return context.strings.chooseIcon;
    }
    if (_unsupported) return null;
    if (_type == RunTargetType.invalid) return context.strings.chooseType;
    if (app.runTarget == null && _type != null) {
      return context.strings.enterTarget;
    }
    if (app.targetExe == null &&
        app.targetClass == null &&
        app.excludeClasses.isEmpty &&
        app.excludeExes.isEmpty) {
      if (app.forceShowSelector) return context.strings.setFilter;
      if (app.runTarget == null) {
        return context.strings.enterFilter;
      }
    }
    return null;
  }

  void _apply() {
    final app = _command();
    final message = _validate(app);
    if (message != null) {
      setState(() => _error = message);
      return;
    }
    if (widget.secondary) {
      Navigator.pop(context, app);
      return;
    }
    Navigator.pop(
      context,
      ActionConfig(
        label: _name.text.trim(),
        iconCodeOrPath: _icon.text.trim(),
        isColorIcon: _color,
        command: _unsupported ? widget.command! : app,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = !widget.secondary && widget.action == null;
    final title = widget.secondary
        ? context.strings.rightClick
        : isNew
        ? context.strings.addAction
        : context.strings.editAction;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.pop(context),
      },
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 680,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _EditorTitle(
                title: title,
                source: widget.secondary ? null : _icon.text.trim(),
                color: _color,
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      _FieldsRow(
                        children: [
                          if (!widget.secondary)
                            TextField(
                              autofocus: true,
                              controller: _name,
                              decoration: InputDecoration(
                                labelText: context.strings.name,
                                hintText: context.strings.browser,
                              ),
                            ),
                          if (!_unsupported)
                            _LaunchType(
                              type: _type,
                              onChanged: (value) =>
                                  setState(() => _type = value),
                            ),
                        ],
                      ),
                      if (_unsupported)
                        Text(context.strings.readOnly(widget.command!.type))
                      else
                        _LaunchFields(
                          target: _target,
                          exe: _exe,
                          type: _type,
                          secondary: widget.secondary,
                          windowClass: _windowClass,
                          onClassChanged: (value) => _windowClass = value,
                          onBrowse: () => _browse(image: false),
                        ),
                      if (!widget.secondary)
                        _IconPicker(
                          controller: _icon,
                          color: _color,
                          onChanged: (color) => setState(() => _color = color),
                          onBrowse: () => _browse(image: true),
                        ),
                      if (!_unsupported)
                        _WindowOptions(
                          selector: _selector,
                          onSelectorChanged: (value) =>
                              setState(() => _selector = value),
                          excludeExes: _excludeExes,
                          onExesChanged: (value) => _excludeExes = value,
                          excludeClasses: _excludeClasses,
                          onClassesChanged: (value) => _excludeClasses = value,
                        ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              _EditorButtons(
                error: _error,
                onApply: _apply,
                label: isNew ? context.strings.add : context.strings.done,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? _trim(String value) => value.trim().isEmpty ? null : value.trim();

List<String> _lines(String value) =>
    value.split('\n').map(_trim).whereType<String>().toList();

class _EditorTitle extends StatelessWidget {
  const _EditorTitle({
    required this.title,
    required this.source,
    required this.color,
  });
  final String title;
  final String? source;
  final bool color;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
      child: Row(
        children: [
          if (source case final icon?) ...[
            CircleAvatar(
              backgroundColor: theme.colorScheme.primary,
              child: ActionIcon(source: icon, size: 22, keepColor: color),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
        ],
      ),
    );
  }
}

class _LaunchType extends StatelessWidget {
  const _LaunchType({required this.type, required this.onChanged});
  final RunTargetType? type;
  final ValueChanged<RunTargetType?> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<RunTargetType?>(
    key: ValueKey(type),
    initialValue: type,
    isExpanded: true,
    decoration: InputDecoration(labelText: context.strings.launchType),
    items: [
      DropdownMenuItem(value: null, child: Text(context.strings.auto)),
      DropdownMenuItem(
        value: RunTargetType.exe,
        child: Text(context.strings.executable),
      ),
      DropdownMenuItem(
        value: RunTargetType.command,
        child: Text(context.strings.command),
      ),
      DropdownMenuItem(
        value: RunTargetType.appId,
        child: Text(context.strings.appId),
      ),
      if (type == RunTargetType.invalid)
        DropdownMenuItem(
          value: RunTargetType.invalid,
          child: Text(context.strings.unsupported),
        ),
    ],
    onChanged: onChanged,
  );
}

class _LaunchFields extends StatelessWidget {
  const _LaunchFields({
    required this.target,
    required this.exe,
    required this.type,
    required this.secondary,
    required this.windowClass,
    required this.onClassChanged,
    required this.onBrowse,
  });
  final TextEditingController target;
  final TextEditingController exe;
  final RunTargetType? type;
  final bool secondary;
  final String windowClass;
  final ValueChanged<String> onClassChanged;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      TextField(
        controller: target,
        autofocus: secondary,
        decoration: InputDecoration(
          labelText: context.strings.target,
          hintText: switch (type) {
            RunTargetType.appId => 'Application User Model ID',
            RunTargetType.command => 'explorer',
            _ => r'C:\Apps\Editor.exe',
          },
          suffixIcon: IconButton(
            tooltip: context.strings.browseExe,
            onPressed: onBrowse,
            icon: const Icon(Icons.folder_open_outlined),
          ),
        ),
      ),
      _FieldsRow(
        children: [
          TextField(
            controller: exe,
            decoration: InputDecoration(
              labelText: context.strings.exeName,
              hintText: 'chrome.exe',
            ),
          ),
          TextFormField(
            initialValue: windowClass,
            onChanged: onClassChanged,
            decoration: InputDecoration(
              labelText: context.strings.windowClass,
              hintText: 'Chrome_WidgetWin_1',
            ),
          ),
        ],
      ),
    ],
  );
}

class _WindowOptions extends StatelessWidget {
  const _WindowOptions({
    required this.selector,
    required this.onSelectorChanged,
    required this.excludeExes,
    required this.onExesChanged,
    required this.excludeClasses,
    required this.onClassesChanged,
  });
  final bool selector;
  final ValueChanged<bool> onSelectorChanged;
  final String excludeExes;
  final ValueChanged<String> onExesChanged;
  final String excludeClasses;
  final ValueChanged<String> onClassesChanged;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(context.strings.filters),
    initiallyExpanded:
        selector || excludeClasses.isNotEmpty || excludeExes.isNotEmpty,
    childrenPadding: const EdgeInsets.only(bottom: 12),
    children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(context.strings.alwaysPicker),
        value: selector,
        onChanged: onSelectorChanged,
      ),
      const SizedBox(height: 10),
      _FieldsRow(
        children: [
          _Exclusions(
            label: context.strings.excludeExe,
            initial: excludeExes,
            onChanged: onExesChanged,
          ),
          _Exclusions(
            label: context.strings.excludeClass,
            initial: excludeClasses,
            onChanged: onClassesChanged,
          ),
        ],
      ),
    ],
  );
}

class _EditorButtons extends StatelessWidget {
  const _EditorButtons({
    required this.error,
    required this.onApply,
    required this.label,
  });
  final String? error;
  final VoidCallback onApply;
  final String label;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hint = ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 68),
      child: SingleChildScrollView(
        child: Text(
          error ?? '',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      ),
    );
    final buttons = Wrap(
      spacing: 8,
      children: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.strings.cancel),
        ),
        FilledButton(onPressed: onApply, child: Text(label)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      child: LayoutBuilder(
        builder: (context, box) => box.maxWidth < 440
            ? Column(spacing: 4, children: [hint, buttons])
            : Row(
                children: [
                  Expanded(child: hint),
                  buttons,
                ],
              ),
      ),
    );
  }
}

class _FieldsRow extends StatelessWidget {
  const _FieldsRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth < 460
        ? Column(spacing: 14, children: children)
        : Row(
            spacing: 14,
            children: [for (final child in children) Expanded(child: child)],
          ),
  );
}

class _Exclusions extends StatelessWidget {
  const _Exclusions({
    required this.label,
    required this.initial,
    required this.onChanged,
  });

  final String label;
  final String initial;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: initial,
    onChanged: onChanged,
    minLines: 2,
    maxLines: 4,
    decoration: InputDecoration(
      labelText: label,
      hintText: context.strings.onePerLine,
    ),
  );
}

class _IconPicker extends StatelessWidget {
  const _IconPicker({
    required this.controller,
    required this.color,
    required this.onChanged,
    required this.onBrowse,
  });

  final TextEditingController controller;
  final bool color;
  final ValueChanged<bool> onChanged;
  final VoidCallback onBrowse;

  List<(IconData, String)> _presets(BuildContext context) => [
    (Icons.apps, context.strings.apps),
    (Icons.public, context.strings.browser),
    (Icons.folder, context.strings.folder),
    (Icons.terminal, context.strings.terminal),
    (Icons.code, context.strings.code),
    (Icons.chat, context.strings.chat),
    (Icons.mail, context.strings.mail),
    (Icons.description, context.strings.document),
    (Icons.image, context.strings.image),
    (Icons.music_note, context.strings.music),
    (Icons.videocam, context.strings.video),
    (Icons.sports_esports, context.strings.games),
  ];

  @override
  Widget build(BuildContext context) {
    final value = controller.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 4,
          children: [
            for (final (icon, name) in _presets(context))
              IconButton.filledTonal(
                tooltip: name,
                isSelected: value == icon.codePoint.toString(),
                icon: Icon(icon, size: 21),
                onPressed: () {
                  controller.text = icon.codePoint.toString();
                  onChanged(false);
                },
              ),
          ],
        ),
        const SizedBox(height: 10),
        _FieldsRow(
          children: [
            TextField(
              controller: controller,
              onChanged: (_) => onChanged(color),
              decoration: InputDecoration(
                labelText: context.strings.iconPath,
                suffixIcon: IconButton(
                  tooltip: context.strings.browseImages,
                  onPressed: onBrowse,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                ),
              ),
            ),
            if (int.tryParse(value) == null)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.strings.originalColors),
                value: color,
                onChanged: (value) => onChanged(value ?? false),
              ),
          ],
        ),
      ],
    );
  }
}

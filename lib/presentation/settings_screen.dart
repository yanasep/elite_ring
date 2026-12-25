import 'dart:io';

import 'package:elite_ring/l10n/strings.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:elite_ring/presentation/action_settings.dart';
import 'package:elite_ring/presentation/activation_settings.dart';
import 'package:elite_ring/presentation/ring_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

/// Manages one draft across ring appearance and action tabs.
class SettingsScreen extends StatelessWidget {
  /// Opens a temporary draft of the current settings.
  const SettingsScreen({
    super.key,
    required this.config,
    this.fileWarning,
    required this.onSave,
    required this.onOpenConfig,
    required this.onClose,
  });

  /// Configuration loaded from disk.
  final AsyncValue<RingConfig> config;

  /// Temporary error while reading an external change.
  final String? fileWarning;

  /// Persists the draft and returns the baseline for subsequent edits.
  final Future<RingConfig> Function(SettingsDraft) onSave;

  /// Returns to the hidden launcher.
  final VoidCallback onClose;

  /// Opens the saved configuration without committing the draft.
  final Future<void> Function() onOpenConfig;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      colorSchemeSeed: const Color(0xff4854be),
      brightness: MediaQuery.platformBrightnessOf(context),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
      ),
    );
    return Theme(
      data: theme,
      child: Material(
        color: theme.colorScheme.surface,
        child: config.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Column(
            children: [
              _TitleBar(onClose: onClose, onOpenConfig: onOpenConfig),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: SelectableText(
                    e is FormatException
                        ? '${context.strings.loadError}\n${configMessage(context.strings, e.message)}'
                        : context.strings.loadError,
                  ),
                ),
              ),
            ],
          ),
          data: (value) => _SettingsPanel(
            config: value,
            fileWarning: fileWarning,
            onOpenConfig: onOpenConfig,
            onSave: onSave,
            onClose: onClose,
          ),
        ),
      ),
    );
  }
}

class _SettingsPanel extends StatefulWidget {
  const _SettingsPanel({
    required this.config,
    required this.fileWarning,
    required this.onSave,
    required this.onOpenConfig,
    required this.onClose,
  });

  final RingConfig config;
  final String? fileWarning;
  final Future<RingConfig> Function(SettingsDraft) onSave;
  final VoidCallback onClose;

  /// Opens the saved configuration without committing the draft.
  final Future<void> Function() onOpenConfig;

  @override
  State<_SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<_SettingsPanel> {
  late SettingsDraft _draft = SettingsDraft(widget.config);
  bool _saving = false;
  bool _current = false;
  bool _conflict = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Dialogs and menus still refer to indices in the old action list.
    _current = ModalRoute.isCurrentOf(context) ?? true;
    _sync();
  }

  @override
  void didUpdateWidget(_SettingsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.config != oldWidget.config) _sync();
  }

  void _sync() {
    if (!_current || _saving || identical(_draft.original, widget.config)) {
      return;
    }
    final next = _draft.rebase(widget.config);
    _conflict = next == null;
    if (next != null) _draft = next;
    _error = null;
  }

  Future<void> _reload() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.strings.discard),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.strings.reload),
          ),
        ],
      ),
    );
    if (!mounted || discard != true) return;
    setState(() {
      _draft = SettingsDraft(widget.config);
      _conflict = false;
      _error = null;
    });
  }

  Future<void> _save({bool closeAfterSave = true}) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await widget.onSave(_draft);
      if (!mounted) return;
      setState(() {
        _draft = SettingsDraft(saved);
        _saving = false;
      });
      if (closeAfterSave) widget.onClose();
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error is FormatException
              ? '${context.strings.saveFailed} ${configMessage(context.strings, error.message)}'
              : context.strings.saveError;
          _sync();
        });
      }
    }
  }

  void _changed() => setState(() {
    _error = null;
    if (_conflict) _sync();
  });

  @override
  Widget build(BuildContext context) {
    final valid = _draft.hasValidRange;
    final canSave =
        !_saving &&
        !_conflict &&
        widget.fileWarning == null &&
        _draft.hasChanges &&
        valid;
    final close = _saving ? null : widget.onClose;
    final warning =
        widget.fileWarning ??
        _error ??
        (_conflict
            ? context.strings.conflict
            : valid
            ? null
            : context.strings.distanceError);
    return CallbackShortcuts(
      bindings: {
        if (close != null)
          const SingleActivator(LogicalKeyboardKey.escape): close,
        if (canSave)
          const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
      },
      child: Focus(
        autofocus: true,
        child: DefaultTabController(
          length: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TitleBar(
                onClose: close,
                onOpenConfig: _saving ? null : widget.onOpenConfig,
              ),
              TabBar(
                tabs: [
                  Tab(text: context.strings.ring),
                  Tab(text: context.strings.actions),
                  Tab(text: context.strings.rightClick),
                ],
              ),
              Expanded(
                child: ExcludeFocus(
                  excluding: _saving,
                  child: AbsorbPointer(
                    absorbing: _saving,
                    child: Builder(
                      builder: (context) {
                        final tabs = DefaultTabController.of(context);
                        return ListenableBuilder(
                          listenable: tabs,
                          builder: (context, _) => IndexedStack(
                            index: tabs.index,
                            children: [
                              _LayoutSettings(
                                draft: _draft,
                                onChanged: _changed,
                              ),
                              ActionSettings(
                                draft: _draft,
                                onChanged: _changed,
                              ),
                              SecondarySettings(
                                draft: _draft,
                                onChanged: _changed,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (_saving)
                const LinearProgressIndicator(minHeight: 1)
              else
                const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    if (warning != null)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 70),
                        child: SingleChildScrollView(
                          child: Text(
                            configMessage(context.strings, warning),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                          ),
                        ),
                      ),
                    if (_conflict && widget.fileWarning == null)
                      TextButton(
                        onPressed: _reload,
                        child: Text(context.strings.reload),
                      ),
                    TextButton(
                      onPressed: close,
                      child: Text(context.strings.cancel),
                    ),
                    OutlinedButton(
                      onPressed: canSave
                          ? () => _save(closeAfterSave: false)
                          : null,
                      child: Text(context.strings.apply),
                    ),
                    FilledButton(
                      onPressed: canSave ? _save : null,
                      child: Text(context.strings.save),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleBar extends StatelessWidget {
  const _TitleBar({required this.onClose, required this.onOpenConfig});
  final Future<void> Function()? onOpenConfig;

  Future<void> _open(BuildContext context) async {
    try {
      await onOpenConfig?.call();
    } on Exception catch (error) {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.strings.openError),
          content: Text(
            error is PathNotFoundException
                ? context.strings.saveFirst
                : context.strings.checkJson,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onPanStart: (_) => windowManager.startDragging(),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 10, 0),
        child: Row(
          children: [
            Icon(Icons.adjust, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.strings.settingsTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: context.strings.openConfig,
              onPressed: onOpenConfig == null ? null : () => _open(context),
              icon: const Icon(Icons.file_open_outlined),
            ),
            IconButton(
              tooltip: context.strings.close,
              onPressed: onClose,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}

class _LayoutSettings extends StatelessWidget {
  const _LayoutSettings({required this.draft, required this.onChanged});

  final SettingsDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final values = draft.dimensions;
    final theme = Theme.of(context);
    final preview = Padding(
      padding: const EdgeInsets.all(20),
      child: RingPreview(dimensions: values, actions: draft.actions(null)),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 640;
        final fields = ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (narrow) SizedBox(height: 220, child: preview),
            ActivationSettings(draft: draft, onChanged: onChanged),
            const Divider(height: 24),
            for (final (key, label, minValue, maxValue) in [
              ('radius', context.strings.radius, 40.0, 190.0),
              ('iconSize', context.strings.iconSize, 16.0, 96.0),
              ('innerRadius', context.strings.deadZone, 0.0, 180.0),
              ('outerRadius', context.strings.closeDistance, 1.0, 500.0),
            ]) ...[
              Row(
                children: [
                  Expanded(child: Text(label)),
                  Text(
                    '${values[key]!.round()} px',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              Slider(
                semanticFormatterCallback: (v) => '$label ${v.round()} px',
                min: minValue,
                max: maxValue,
                value: values[key]!.clamp(minValue, maxValue),
                onChanged: (v) {
                  draft.setDimension(key, v.roundToDouble());
                  onChanged();
                },
              ),
            ],
            const Divider(height: 32),
            DropdownButtonFormField<AppLanguage>(
              key: ValueKey(draft.language),
              initialValue: draft.language,
              decoration: InputDecoration(labelText: context.strings.language),
              isExpanded: true,
              items: [
                DropdownMenuItem(
                  value: AppLanguage.system,
                  child: Text(context.strings.system),
                ),
                const DropdownMenuItem(
                  value: AppLanguage.en,
                  child: Text('English'),
                ),
                const DropdownMenuItem(
                  value: AppLanguage.ja,
                  child: Text('日本語'),
                ),
              ],
              onChanged: (language) {
                if (language == null) return;
                draft.language = language;
                onChanged();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.strings.moveWindows),
              value: draft.moveToCursorMonitor,
              onChanged: (value) {
                draft.moveToCursorMonitor = value;
                onChanged();
              },
            ),
          ],
        );
        if (narrow) return fields;
        return Row(
          children: [
            Expanded(child: preview),
            Expanded(child: fields),
          ],
        );
      },
    );
  }
}

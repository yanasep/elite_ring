import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_draft.dart';
import 'package:elite_ring/presentation/action_settings.dart';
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
    required this.onSave,
    required this.onClose,
  });

  /// Configuration loaded from disk.
  final AsyncValue<RingConfig> config;

  /// Persists the entire edit session together.
  final Future<void> Function(SettingsDraft) onSave;

  /// Returns to the hidden launcher.
  final VoidCallback onClose;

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
              _TitleBar(onClose: onClose),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: SelectableText('config.json を読み込めませんでした。\n$e'),
                ),
              ),
            ],
          ),
          data: (value) =>
              _SettingsPanel(config: value, onSave: onSave, onClose: onClose),
        ),
      ),
    );
  }
}

class _SettingsPanel extends StatefulWidget {
  const _SettingsPanel({
    required this.config,
    required this.onSave,
    required this.onClose,
  });

  final RingConfig config;
  final Future<void> Function(SettingsDraft) onSave;
  final VoidCallback onClose;

  @override
  State<_SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<_SettingsPanel> {
  late final _draft = SettingsDraft(widget.config);
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_draft);
      if (mounted) widget.onClose();
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '保存できませんでした。$error';
        });
      }
    }
  }

  void _changed() => setState(() => _error = null);

  @override
  Widget build(BuildContext context) {
    final valid = _draft.hasValidRange;
    final canSave = !_saving && _draft.hasChanges && valid;
    final close = _saving ? null : widget.onClose;
    final warning = _error ?? (valid ? null : '「リング」で閉じる距離を無反応範囲より大きくしてください。');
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
            children: [
              _TitleBar(onClose: close),
              const TabBar(
                tabs: [
                  Tab(text: 'リング'),
                  Tab(text: 'アクション'),
                  Tab(text: '右クリック'),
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
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 70),
                        child: SingleChildScrollView(
                          child: Text(
                            warning ??
                                (_draft.usesInitialDistance
                                    ? '初回の配置に合わせて閉じる距離を 180 px に設定します。'
                                    : _draft.hasChanges
                                    ? '未保存の変更があります'
                                    : ''),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: warning == null
                                      ? null
                                      : Theme.of(context).colorScheme.error,
                                ),
                          ),
                        ),
                      ),
                    ),
                    TextButton(onPressed: close, child: const Text('キャンセル')),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: canSave ? _save : null,
                      child: Text(_saving ? '保存中…' : '保存'),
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
  const _TitleBar({required this.onClose});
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
                'Elite Ring  /  設定',
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: '閉じる',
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
            for (final (key, label, minValue, maxValue) in const [
              ('radius', 'リングの半径', 40.0, 190.0),
              ('iconSize', 'アイコンサイズ', 16.0, 96.0),
              ('innerRadius', '中央の無反応範囲', 0.0, 180.0),
              ('outerRadius', 'リングを閉じる距離', 1.0, 500.0),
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
                  draft.layout[key] = v.roundToDouble();
                  onChanged();
                },
              ),
            ],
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

import 'dart:async';

import 'package:elite_ring/l10n/strings.dart';
import 'package:elite_ring/application/app_lifecycle_controller.dart';
import 'package:elite_ring/application/window_display_controller.dart';
import 'package:elite_ring/data/providers.dart';
import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/data/settings_repository.dart';
import 'package:elite_ring/presentation/action_ring.dart';
import 'package:elite_ring/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EliteRingApp extends ConsumerStatefulWidget {
  const EliteRingApp({super.key});

  @override
  ConsumerState<EliteRingApp> createState() {
    return _EliteRingAppState();
  }
}

class _EliteRingAppState extends ConsumerState<EliteRingApp>
    with WidgetsBindingObserver {
  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ref.read(appLifecycleControllerProvider).initialize(ref));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<WindowDisplayState>(windowDisplayStateProvider, (
      previous,
      next,
    ) {
      unawaited(
        ref
            .read(windowDisplayControllerProvider)
            .applyStateChange(ref: ref, previous: previous, next: next),
      );
    });

    final asyncConfig = ref.watch(configRepositoryProvider);
    final settingsVisible = ref.watch(settingsVisibleProvider);
    final windowSelectorWindows = ref.watch(windowSelectorWindowsProvider);
    final isWindowSelectorVisible = windowSelectorWindows != null;
    final windowSelectorDestination = ref.watch(
      windowSelectorDestinationProvider,
    );
    final canStartAnimation = ref.watch(canStartGridAnimationProvider);
    final platformServices = ref.watch(appPlatformServicesProvider);

    final language = asyncConfig.value?.language ?? AppLanguage.system;
    final locale = displayLocale(
      language,
      WidgetsBinding.instance.platformDispatcher.locale,
    );
    final strings = lookupAppLocalizations(locale);
    return MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: settingsVisible
            ? SettingsScreen(
                config: asyncConfig,
                fileWarning: ref
                    .watch(configWatchProvider)
                    .when(
                      data: (warning) => warning,
                      loading: () => null,
                      error: (_, _) => strings.monitorError,
                    ),
                onOpenConfig: () async {
                  final file = await ref
                      .read(configRepositoryProvider.notifier)
                      .configFile();
                  await platformServices.openFile(file.absolute.path);
                },
                onSave: ref.read(configRepositoryProvider.notifier).save,
                onClose: () => ref
                    .read(settingsVisibleProvider.notifier)
                    .updateValue(false),
              )
            : Stack(
                children: [
                  Offstage(
                    offstage: isWindowSelectorVisible,
                    child: asyncConfig.when(
                      loading: () => const _LoadingWidget(),
                      error: (_, _) => Container(
                        color: Colors.white,
                        child: Text(
                          strings.loadError,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      data: (config) => ActionRing(
                        viewModel: ActionRingViewModel(config: config),
                      ),
                    ),
                  ),
                  if (windowSelectorWindows != null &&
                      windowSelectorDestination != null)
                    platformServices.buildWindowSelector(
                      windows: windowSelectorWindows,
                      destinationId: windowSelectorDestination,
                      onSelect: (window) {
                        ref.read(commandExecutorProvider).focusApp(window);
                        ref.read(windowSelectorWindowsProvider.notifier).hide();
                      },
                      onBackgroundTap: () {
                        ref.read(windowSelectorWindowsProvider.notifier).hide();
                      },
                      canStartAnimation: canStartAnimation,
                    ),
                ],
              ),
      ),
    );
  }
}

class _LoadingWidget extends StatelessWidget {
  const _LoadingWidget();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: SizedBox(
          width: 50,
          height: 50,
          child: CircularProgressIndicator(strokeWidth: 7.0),
        ),
      ),
    );
  }
}

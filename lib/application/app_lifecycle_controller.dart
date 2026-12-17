import 'package:elite_ring/data/providers.dart';
import 'package:elite_ring/data/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appLifecycleControllerProvider = Provider<AppLifecycleController>((ref) {
  return const AppLifecycleController();
});

final class AppLifecycleController {
  const AppLifecycleController();

  Future<void> initialize(WidgetRef ref) async {
    final platformServices = ref.read(appPlatformServicesProvider);
    final destinationNotifier = ref.read(
      windowSelectorDestinationProvider.notifier,
    );

    platformServices.registerActivationHotKey(
      onDown: () {
        if (ref.read(settingsVisibleProvider)) return;
        ref.read(isShowInputNotifierProvider.notifier).updateValue(true);
      },
      onUp: () {
        ref.read(isShowInputNotifierProvider.notifier).updateValue(false);
      },
    );

    await platformServices.initializeTray(
      onSettings: () {
        if (ref.read(actionRingVisibleProvider)) return;
        ref.read(settingsVisibleProvider.notifier).updateValue(true);
        ref.read(windowSelectorWindowsProvider.notifier).hide();
      },
      onRefresh: () {
        if (!ref.read(settingsVisibleProvider)) refresh(ref);
      },
      onExit: platformServices.exitApplication,
    );

    final destinationId = await platformServices
        .getWindowSelectorDestinationId();
    destinationNotifier.updateValue(destinationId);
  }

  void refresh(WidgetRef ref) {
    ref.read(configRepositoryProvider.notifier).loadSettings();
    ref.read(isShowInputNotifierProvider.notifier).updateValue(false);
    ref.read(hoveredButtonIndexProvider.notifier).updateIndex(null);
    ref.read(executedButtonIndexProvider.notifier).updateIndex(null);
  }
}

import 'package:elite_ring/application/overlay_window_initializer.dart';
import 'package:elite_ring/data/providers.dart';
import 'package:elite_ring/platform/current_platform_services.dart';
import 'package:elite_ring/presentation/app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> bootstrapEliteRing() async {
  WidgetsFlutterBinding.ensureInitialized();

  await const OverlayWindowInitializer().initialize();

  final platformServices = createAppPlatformServices();
  await platformServices.initialize();

  runApp(
    ProviderScope(
      overrides: [
        appPlatformServicesProvider.overrideWithValue(platformServices),
      ],
      child: const EliteRingApp(),
    ),
  );
}

import 'package:elite_ring/platform/app_platform_services.dart';
import 'package:elite_ring/platform/windows/windows_platform_services.dart';

AppPlatformServices createAppPlatformServices() {
  return WindowsPlatformServices();
}

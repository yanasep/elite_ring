import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/platform/window_candidate.dart';

abstract interface class CommandExecutor {
  Future<void> execute(CommandConfig command);

  void focusApp(WindowCandidate window);
}

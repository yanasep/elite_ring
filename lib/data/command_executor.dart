import 'package:elite_ring/platform/window_candidate.dart';

abstract interface class CommandExecutor {
  Future<void> execute(Map<String, dynamic> args);

  void focusApp(WindowCandidate window);
}

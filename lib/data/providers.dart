
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HoveredButtonIndexNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void updateIndex(int? index) => state = index;
}

final hoveredButtonIndexProvider =
    NotifierProvider<HoveredButtonIndexNotifier, int?>(HoveredButtonIndexNotifier.new);


// class 
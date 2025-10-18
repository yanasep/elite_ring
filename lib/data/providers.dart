
import 'package:flutter_riverpod/flutter_riverpod.dart';

class IntValueNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void updateIndex(int? index) => state = index;
}

final hoveredButtonIndexProvider =
    NotifierProvider<IntValueNotifier, int?>(IntValueNotifier.new);

final executedButtonIndexProvider =
    NotifierProvider<IntValueNotifier, int?>(IntValueNotifier.new);


class IsShowNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void updateValue(bool isShow) => state = isShow;
}

final isShowInputNotifierProvider =
    NotifierProvider<IsShowNotifier, bool>(IsShowNotifier.new);
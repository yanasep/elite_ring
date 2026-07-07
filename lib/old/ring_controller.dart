// import 'dart:async';
// import 'package:elite_ring/data/settings_repository.dart';
// import 'package:riverpod_annotation/riverpod_annotation.dart';

// part 'ring_controller.g.dart';

// @riverpod
// class RingController extends _$RingController {
//   @override
//   FutureOr<void> build() {
//     // no-op
//   }

//   Future<void> loadSettings() async {
//     final repository = ref.read(configRepositoryProvider);
//     state = const AsyncLoading();
//     state = await AsyncValue.guard(() => repository.loadSettings());
//   }
// }

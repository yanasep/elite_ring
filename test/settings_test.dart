import 'package:elite_ring/data/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('RingConfig keeps the existing default geometry', () {
    final config = RingConfig(actions: []);

    expect(config.radius, 100);
    expect(config.innerRadius, 10);
    expect(config.outerRadius, 10);
    expect(config.iconSize, 56);
  });
}

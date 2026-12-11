import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/state/app_state.dart';

import '../fakes.dart';

void main() {
  test('peopleSeed comes from the constructor when given', () {
    final s = AppState(repo: FakeRepository(), reminders: FakeScheduler(), peopleSeed: 7);
    expect(s.peopleSeed, 7);
  });

  test('peopleSeed is new for each app start otherwise', () {
    final seeds = {
      for (var i = 0; i < 5; i++) AppState(repo: FakeRepository(), reminders: FakeScheduler()).peopleSeed,
    };
    expect(seeds.length, greaterThan(1));
    expect(seeds.every((s) => s >= 0 && s < 1 << 30), isTrue);
  });
}

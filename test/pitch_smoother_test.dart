import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/audio/pitch_smoother.dart';

import 'signals.dart';

void main() {
  const interval = 1024 / testRate;
  late PitchSmoother smoother;
  setUp(() => smoother = PitchSmoother(interval: interval));

  int readings(double seconds) => (seconds / interval).round();
  double shifted(double cents) => 110 * math.pow(2, cents / 1200).toDouble();

  test('a wobbling string barely moves the needle', () {
    final random = math.Random(1);
    final shown = [
      for (var i = 0; i < readings(4); i++)
        cents(
          smoother.add(shifted(10 +
              6 * math.sin(2 * math.pi * 5 * i * interval) +
              4 * (random.nextDouble() - 0.5)))!,
          110,
        ),
    ].skip(readings(1)).toList();
    // The sound moves by 12 cents or more.
    expect(
      shown.reduce(math.max) - shown.reduce(math.min),
      lessThan(3),
    );
    expect(shown.last, closeTo(10, 2));
  });

  test('follows the peg', () {
    smoother.add(shifted(-40));
    late double shown;
    for (var i = 0; i < readings(1); i++) {
      shown = smoother.add(shifted(0))!;
    }
    expect(cents(shown, 110), closeTo(0, 4));
    for (var i = 0; i < readings(1); i++) {
      shown = smoother.add(shifted(0))!;
    }
    expect(cents(shown, 110), closeTo(0, 0.5));
  });

  test('the slower the needle, the calmer and the later', () {
    final wobbles = <double>[];
    final delays = <int>[];
    for (final speed in NeedleSpeed.values) {
      final wobbling = PitchSmoother(interval: interval, speed: speed);
      final shown = [
        for (var i = 0; i < readings(6); i++)
          cents(
            wobbling.add(shifted(6 * math.sin(2 * math.pi * 5 * i * interval)))!,
            110,
          ),
      ].skip(readings(3));
      wobbles.add(shown.reduce(math.max) - shown.reduce(math.min));

      final turning = PitchSmoother(interval: interval, speed: speed)
        ..add(shifted(-40));
      var delay = 1;
      while (cents(turning.add(shifted(0))!, 110) < -5) {
        delay++;
      }
      delays.add(delay);
    }
    // Slow, normal, fast. The sound itself moves by 12 cents.
    expect(wobbles[0], lessThan(wobbles[1] / 1.5));
    expect(wobbles[1], lessThan(wobbles[2] / 2));
    expect(wobbles[2], lessThan(12));
    expect(delays[0], greaterThan(delays[1]));
    expect(delays[1], greaterThan(delays[2]));
    expect(delays[0], lessThan(readings(2)));
    printOnFailure('$wobbles $delays');
  });

  test('another note is shown at once', () {
    smoother.add(110);
    expect(smoother.add(146.83), 146.83);
  });

  test('the last value stays for a moment', () {
    smoother.add(110);
    for (var i = 0; i < readings(PitchSmoother.holdSeconds); i++) {
      expect(smoother.add(null), 110);
      expect(smoother.holding, isTrue);
    }
    expect(smoother.add(null), isNull);
    expect(smoother.holding, isFalse);
  });

  test('a gap in a fading sound does not make the needle jump', () {
    smoother
      ..add(110)
      ..add(null);
    expect(cents(smoother.add(shifted(10))!, 110), inExclusiveRange(0, 2));
    expect(smoother.holding, isFalse);
  });
}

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
      lessThan(4),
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
    for (var step = 0; step <= NeedleSpeed.max; step++) {
      final speed = NeedleSpeed(step);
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
    printOnFailure('$wobbles $delays');
    for (var step = 1; step <= NeedleSpeed.max; step++) {
      expect(wobbles[step], greaterThan(wobbles[step - 1]));
      expect(delays[step], lessThanOrEqualTo(delays[step - 1]));
      expect(
        NeedleSpeed(step).glide,
        lessThan(NeedleSpeed(step - 1).glide),
      );
    }
    // The sound itself moves by 12 cents.
    expect(wobbles.last, lessThan(12));
    expect(delays.first, lessThan(readings(2)));
    expect(delays[NeedleSpeed.standard.step], lessThan(readings(0.35)));
    expect(delays.last, lessThan(readings(0.1)));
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

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/app_info.dart';

void main() {
  test('the scripts and the app use the same name', () {
    final lines = File('tool/app.env').readAsLinesSync();
    expect(lines, contains('APP_NAME=$appName'));
  });

  test('the app shows the version of pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(appVersion, version!.group(1));
  });

  test('the build number follows the version when there is one', () {
    expect(versionLabel(version: '1.2.3', build: '28'), '1.2.3 (28)');
    expect(versionLabel(version: '1.2.3', build: ''), '1.2.3');
  });

  test('every build of the pipeline is given its number', () {
    for (final (file, builds) in [
      ('.github/workflows/ci.yml', 5),
      ('tool/build_android_release.sh', 1),
    ]) {
      final text = File(file).readAsStringSync();
      int count(String pattern) => RegExp(pattern).allMatches(text).length;
      expect(count(r'flutter build \S+ --release'), builds, reason: file);
      expect(count('--build-number[ =]'), builds, reason: file);
      expect(
        count('--dart-define[ =]BUILD_NUMBER='),
        builds,
        reason: file,
      );
    }
  });
}

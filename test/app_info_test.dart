import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tempitch/app_info.dart';

void main() {
  test('the scripts and the app use the same name', () {
    final lines = File('tool/app.env').readAsLinesSync();
    expect(lines, contains('APP_NAME=$appName'));
  });
}

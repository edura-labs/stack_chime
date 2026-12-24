import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

/// Every test fails if a controller, focus node or layer is left behind.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  LeakTesting.enable();
  final fonts = Directory('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts');
  if (fonts.existsSync()) {
    final roboto = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final file = File('${fonts.path}/Roboto-$weight.ttf');
      roboto.addFont(file.readAsBytes().then((bytes) => bytes.buffer.asByteData()));
    }
    await roboto.load();
  }
  await testMain();
}

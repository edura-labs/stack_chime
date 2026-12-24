// ignore_for_file: deprecated_member_use

@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'readme_samples.dart' as samples;

String _bare(String code) => code.replaceAll(RegExp(r'[\s,;]+'), '');

void main() {
  samples.main();

  test('every Dart sample is compiled', () {
    final readme = File('README.md').readAsStringSync();
    final compiled = _bare(File('test/readme_samples.dart').readAsStringSync());
    final blocks = [
      for (final match in RegExp(r'```dart\n([\s\S]*?)```').allMatches(readme)) match.group(1)!,
    ];
    expect(blocks.length, greaterThan(10));
    for (final block in blocks) {
      expect(compiled.contains(_bare(block)), isTrue, reason: 'Not in readme_samples.dart:\n$block');
    }
  });

  testWidgets('the app samples run', (tester) async {
    for (final app in [samples.material(), samples.cupertino(), samples.widgets(), samples.contextFree()]) {
      await tester.pumpWidget(app);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
    await tester.pumpWidget(samples.contextFree());
    samples.first(tester.element(find.byType(samples.HomePage)));
    samples.deleteNote(() {});
    samples.card();
    await tester.pumpAndSettle();
    expect(find.text('Lunch at one?'), findsOneWidget);
    samples.toasts.dismissAll();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    samples.toasts.dispose();
  });
}

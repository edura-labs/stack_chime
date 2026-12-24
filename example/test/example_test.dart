// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stack_chime_example/main.dart';

void main() {
  testWidgets('every demo runs', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    for (final name in ['Success', 'Undo', 'Loading to success', 'Stays until dismissed', 'Custom card']) {
      await tester.tap(find.text(name));
      await tester.pump(const Duration(milliseconds: 500));
      expect(toasts.visible, hasLength(1), reason: name);
      await tester.pump(const Duration(seconds: 3));
      toasts.dismissAll();
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Three at once'));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(toasts.visible, hasLength(3));
    for (final name in ['At the top', 'Dark', 'Right to left']) {
      await tester.ensureVisible(find.text(name));
      await tester.pump();
      await tester.tap(find.text(name), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    }
    toasts.dismissAll();
    await tester.pumpWidget(const SizedBox());
  });
}

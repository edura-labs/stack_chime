// ignore_for_file: deprecated_member_use

@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stack_chime/stack_chime.dart';

import 'support.dart';

/// Text and shadows differ slightly between systems, so these pictures are only compared on macOS.
void main() {
  final skip = !Platform.isMacOS;
  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      late StackChimeController toasts;
      setUp(() => toasts = StackChimeController());
      tearDown(() => toasts.dispose());

      Future<void> start(
        WidgetTester tester, {
        StackChimeOptions options = const StackChimeOptions(),
        TextDirection direction = TextDirection.ltr,
        double text = 1,
      }) async {
        tester.view
          ..physicalSize = const Size(390, 420)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          app(
            controller: toasts,
            options: options,
            direction: direction,
            theme: ThemeData(brightness: brightness, fontFamily: 'Roboto'),
            media: (data) => data.copyWith(textScaler: TextScaler.linear(text)),
          ),
        );
        toasts
          ..show(const Chime(title: 'Ada joined the call'))
          ..show(const Chime(title: 'Battery at 10%', message: 'Plug in soon.', kind: ChimeKind.warning))
          ..show(
            Chime(title: 'Note deleted', kind: ChimeKind.success, action: ChimeAction(label: 'Undo', onPressed: () {})),
          );
        await tester.settle();
      }

      Future<void> picture(String name) =>
          expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${brightness.name}_$name.png'));

      testWidgets('stack, opening and list', (tester) async {
        await start(tester);
        await picture('stack');
        final finger = await tester.startGesture(tester.getCenter(find.text('Note deleted')));
        await finger.moveBy(const Offset(0, -30));
        await finger.moveBy(const Offset(0, -70));
        await tester.pump();
        await picture('opening');
        await finger.up();
        await tester.settle();
        await picture('list');
      }, skip: skip);

      testWidgets('halfway through a swipe', (tester) async {
        await start(tester);
        final finger = await tester.startGesture(tester.getCenter(find.text('Note deleted')));
        await finger.moveBy(const Offset(30, 0));
        await finger.moveBy(const Offset(170, 0));
        await tester.pump();
        await picture('swipe');
        await finger.up();
        await tester.settle();
      }, skip: skip);

      testWidgets('large text, right to left', (tester) async {
        await start(tester, direction: TextDirection.rtl, text: 2);
        await picture('large_rtl');
      }, skip: skip);

      testWidgets('loading, error and blur at the top', (tester) async {
        await start(
          tester,
          options: StackChimeOptions(
            alignment: AlignmentDirectional.topCenter,
            closeButton: ChimeCloseButton.always,
            style: ChimeStyle(
              blur: 12,
              shape: const StadiumBorder(),
              gradient: LinearGradient(
                colors: brightness == Brightness.dark
                    ? const [Color(0xCC1F242E), Color(0xCC39404D)]
                    : const [Color(0xCCFFFFFF), Color(0xCCE1E4EA)],
              ),
            ),
          ),
        );
        toasts
          ..dismissAll()
          ..show(const Chime(title: 'Uploading', kind: ChimeKind.loading))
          ..show(const Chime(title: 'Upload failed', message: 'Check your connection.', kind: ChimeKind.error))
          ..expand();
        await tester.settle();
        await picture('blur');
      }, skip: skip);
    });
  }
}

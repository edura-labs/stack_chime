// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stack_chime/stack_chime.dart';

/// A small app with a button in the middle, so tests can check that taps still reach it.
Widget app({
  StackChimeController? controller,
  StackChimeOptions options = const StackChimeOptions(),
  ThemeData? theme,
  MediaQueryData Function(MediaQueryData)? media,
  TextDirection direction = TextDirection.ltr,
  VoidCallback? onPage,
}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: (media ?? (data) => data)(MediaQuery.of(context)),
        child: Directionality(
          textDirection: direction,
          child: StackChime(controller: controller, options: options, child: child!),
        ),
      ),
      home: Scaffold(body: Center(child: TextButton(onPressed: onPage ?? () {}, child: const Text('Page')))),
    );

extension Cards on WidgetTester {
  /// The card on screen around [text], after the stack's own scaling.
  Rect card(String text) {
    final finder = find.ancestor(of: find.text(text), matching: find.byType(MouseRegion)).first;
    final box = renderObject<RenderBox>(finder);
    return MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
  }

  /// Runs animations without letting toasts time out.
  Future<void> settle([int milliseconds = 900]) async {
    for (var i = 0; i < milliseconds; i += 30) {
      await pump(const Duration(milliseconds: 30));
    }
  }
}

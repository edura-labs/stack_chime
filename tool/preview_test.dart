// ignore_for_file: deprecated_member_use

// Draws the README's animated previews:
//   flutter test tool/preview_test.dart && sh tool/preview.sh
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stack_chime/stack_chime.dart';

const _size = Size(390, 300);
const _frame = Duration(milliseconds: 40);

void main() {
  for (final brightness in Brightness.values) {
    final scenes = <String, Future<void> Function(WidgetTester, StackChimeController, Future<void> Function(int))>{
      'stack': (tester, toasts, film) async {
        toasts.show(const Chime(title: 'Ada joined the call'));
        await film(700);
        toasts.show(const Chime(title: 'Battery at 10%', message: 'Plug in soon.', kind: ChimeKind.warning));
        await film(700);
        toasts.show(
          Chime(title: 'Note deleted', kind: ChimeKind.success, action: ChimeAction(label: 'Undo', onPressed: () {})),
        );
        await film(900);
        final finger = await tester.startGesture(tester.getCenter(find.text('Note deleted')));
        for (var i = 0; i < 12; i++) {
          await finger.moveBy(const Offset(0, -9));
          await film(40);
        }
        await finger.up();
        await film(1400);
        toasts.collapse();
        await film(900);
      },
      'swipe': (tester, toasts, film) async {
        toasts
          ..show(const Chime(title: 'Ada joined the call'))
          ..show(const Chime(title: 'Battery at 10%', message: 'Plug in soon.', kind: ChimeKind.warning))
          ..show(const Chime(title: 'Backup finished', message: '248 photos', kind: ChimeKind.success));
        await film(1100);
        for (final name in ['Backup finished', 'Battery at 10%', 'Ada joined the call']) {
          final finger = await tester.startGesture(tester.getCenter(find.text(name)));
          for (var i = 0; i < 11; i++) {
            await finger.moveBy(Offset(4.0 + i * 2.5, 0));
            await film(40);
          }
          await finger.up();
          await film(800);
        }
      },
      'update': (tester, toasts, film) async {
        toasts.show(const Chime(id: 'upload', title: 'Uploading photos', kind: ChimeKind.loading));
        await film(1800);
        toasts.show(
          const Chime(id: 'upload', title: 'Uploaded', message: '12 photos', kind: ChimeKind.success),
        );
        await film(1800);
        toasts.dismissAll();
        await film(500);
      },
    };
    for (final MapEntry(key: name, value: scene) in scenes.entries) {
      testWidgets('$name, ${brightness.name}', (tester) async {
        debugDisableShadows = false;
        tester.view
          ..physicalSize = _size * 2
          ..devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final toasts = StackChimeController();
        final frame = GlobalKey();
        final folder = Directory('build/preview/${name}_${brightness.name}');
        if (folder.existsSync()) folder.deleteSync(recursive: true);
        folder.createSync(recursive: true);
        var count = 0;

        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(brightness: brightness, fontFamily: 'Roboto'),
              builder: (context, child) => StackChime(controller: toasts, child: child!),
              home:
                  ColoredBox(color: brightness == Brightness.dark ? const Color(0xFF0F1218) : const Color(0xFFF3F5F9)),
            ),
          ),
        );

        Future<void> film(int milliseconds) async {
          for (var at = 0; at < milliseconds; at += _frame.inMilliseconds) {
            await tester.pump(_frame);
            final boundary = frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
              image.dispose();
              File('${folder.path}/${'${count++}'.padLeft(4, '0')}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
            });
          }
        }

        await scene(tester, toasts, film);
        await tester.pumpWidget(const SizedBox());
        toasts.dispose();
        debugDisableShadows = true;
      });
    }
  }
}

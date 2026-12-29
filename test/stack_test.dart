// ignore_for_file: deprecated_member_use

import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType, SemanticsAction;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stack_chime/stack_chime.dart';

import 'support.dart';

void main() {
  late StackChimeController toasts;
  setUp(() => toasts = StackChimeController());
  tearDown(() => toasts.dispose());

  Future<void> three(WidgetTester tester, {StackChimeOptions options = const StackChimeOptions()}) async {
    await tester.pumpWidget(app(controller: toasts, options: options));
    for (final name in ['One', 'Two', 'Three']) {
      toasts.show(Chime(id: name, title: name));
      await tester.settle(300);
    }
    await tester.settle(600);
  }

  group('stack', () {
    testWidgets('puts older toasts behind, smaller and offset', (tester) async {
      await three(tester);
      final one = tester.card('One'), two = tester.card('Two'), three_ = tester.card('Three');
      expect(three_.bottom, closeTo(600 - 16, .5));
      expect(two.top, closeTo(three_.top - 10, .5));
      expect(one.top, closeTo(three_.top - 20, .5));
      expect(two.width, closeTo(three_.width * .95, .5));
      expect(one.width, closeTo(three_.width * .9, .5));
    });

    testWidgets('opens into a list on a tap, and closes on another', (tester) async {
      await three(tester);
      await tester.tap(find.text('Three'));
      await tester.settle();
      expect(toasts.isExpanded, isTrue);
      expect(tester.card('Two').bottom, closeTo(tester.card('Three').top - 8, .5));
      expect(tester.card('One').width, closeTo(tester.card('Three').width, .5));
      await tester.tap(find.text('Two'));
      await tester.settle();
      expect(toasts.isExpanded, isFalse);
    });

    testWidgets('opens and closes with a drag', (tester) async {
      await three(tester);
      await tester.drag(find.text('Three'), const Offset(0, -90));
      await tester.settle();
      expect(toasts.isExpanded, isTrue);
      await tester.drag(find.text('Three'), const Offset(0, 90));
      await tester.settle();
      expect(toasts.isExpanded, isFalse);
      expect(toasts.visible, hasLength(3));
    });

    testWidgets('a short drag springs back', (tester) async {
      await three(tester);
      final before = tester.card('Two');
      await tester.timedDrag(find.text('Three'), const Offset(0, -30), const Duration(seconds: 1));
      await tester.settle();
      expect(toasts.isExpanded, isFalse);
      expect(tester.card('Two').top, closeTo(before.top, .5));
    });

    testWidgets('sits at the top when asked, and drags the other way', (tester) async {
      await three(tester, options: const StackChimeOptions(alignment: AlignmentDirectional.topCenter));
      expect(tester.card('Three').top, closeTo(16, .5));
      expect(tester.card('Two').bottom, closeTo(tester.card('Three').bottom + 10, .5));
      await tester.drag(find.text('Three'), const Offset(0, 90));
      await tester.settle();
      expect(toasts.isExpanded, isTrue);
      expect(tester.card('Two').top, closeTo(tester.card('Three').bottom + 8, .5));
    });

    testWidgets('can keep the oldest in front', (tester) async {
      await three(tester, options: const StackChimeOptions(order: ChimeOrder.oldestInFront));
      expect(tester.card('Two').top, lessThan(tester.card('One').top));
      expect(tester.card('One').width, greaterThan(tester.card('Three').width));
    });

    testWidgets('gives cards behind the height of the front one', (tester) async {
      await tester
          .pumpWidget(app(controller: toasts, options: const StackChimeOptions(closeButton: ChimeCloseButton.never)));
      toasts.show(Chime(title: 'Long', message: 'words ' * 60));
      await tester.settle();
      final alone = tester.card('Long').height;
      toasts.show(const Chime(title: 'Short'));
      await tester.settle();
      expect(tester.card('Long').height, closeTo(tester.card('Short').height * .95, 1));
      toasts.expand();
      await tester.settle();
      expect(tester.card('Long').height, closeTo(alone, .5));
    });

    testWidgets('scrolls a list taller than the screen', (tester) async {
      tester.view.physicalSize = const Size(320, 300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(controller: toasts));
      for (final name in ['One', 'Two', 'Three']) {
        toasts.show(Chime(title: name, message: 'words ' * 60));
      }
      await tester.settle();
      toasts.expand();
      await tester.settle();
      expect(tester.card('One').top, lessThan(0));
      await tester.dragFrom(const Offset(160, 150), const Offset(0, 3000));
      await tester.settle();
      expect(tester.card('One').top, closeTo(16, 1));
      expect(tester.takeException(), isNull);
    });
  });

  group('swipe', () {
    testWidgets('dismisses to either side and brings the next one forward', (tester) async {
      ChimeDismissReason? why;
      await three(tester);
      toasts.update('Three', Chime(id: 'Three', title: 'Three', onDismissed: (reason) => why = reason));
      await tester.pump();
      await tester.fling(find.text('Three'), const Offset(-200, 0), 1500);
      await tester.settle();
      expect(why, ChimeDismissReason.swipe);
      expect(find.text('Three'), findsNothing);
      expect(tester.card('Two').bottom, closeTo(584, .5));
    });

    testWidgets('a slow, short swipe springs back', (tester) async {
      await three(tester);
      await tester.timedDrag(find.text('Three'), const Offset(60, 0), const Duration(seconds: 1));
      await tester.settle();
      expect(toasts.visible, hasLength(3));
      expect(tester.card('Three').center.dx, closeTo(400, .5));
    });

    testWidgets('towards the edge', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      toasts.show(const Chime(title: 'One'));
      await tester.settle();
      await tester.fling(find.text('One'), const Offset(0, 60), 1500);
      await tester.settle();
      expect(toasts.visible, isEmpty);
    });

    for (final (direction, dx, gone) in [
      (TextDirection.ltr, -400.0, true),
      (TextDirection.ltr, 400.0, false),
      (TextDirection.rtl, 400.0, true),
      (TextDirection.rtl, -400.0, false),
    ]) {
      testWidgets('only to the start, $direction, $dx', (tester) async {
        const options = StackChimeOptions(swipes: {ChimeSwipe.start});
        await tester.pumpWidget(app(controller: toasts, options: options, direction: direction));
        toasts.show(const Chime(title: 'One'));
        await tester.settle();
        await tester.drag(find.text('One'), Offset(dx, 0));
        await tester.settle();
        expect(toasts.visible.isEmpty, gone);
      });
    }

    testWidgets('never, when no direction is allowed', (tester) async {
      await tester.pumpWidget(app(controller: toasts, options: const StackChimeOptions(swipes: {})));
      toasts.show(const Chime(title: 'One'));
      await tester.settle();
      await tester.fling(find.text('One'), const Offset(300, 0), 2000);
      await tester.fling(find.text('One'), const Offset(0, 40), 2000);
      await tester.settle();
      expect(toasts.visible, hasLength(1));
    });
  });

  group('time', () {
    testWidgets('a toast leaves when its time is up', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      final why = <ChimeDismissReason>[];
      toasts.show(Chime(title: 'One', onDismissed: why.add));
      await tester.pump(const Duration(milliseconds: 4900));
      expect(toasts.visible, hasLength(1));
      await tester.pump(const Duration(milliseconds: 200));
      expect(why, [ChimeDismissReason.timeout]);
      await tester.settle();
      expect(find.text('One'), findsNothing);
    });

    testWidgets('waits while a finger is on it', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      toasts.show(const Chime(title: 'One'));
      await tester.settle();
      final finger = await tester.startGesture(tester.getCenter(find.text('One')));
      expect(toasts.isPaused, isTrue);
      await tester.pump(const Duration(seconds: 20));
      expect(toasts.visible, hasLength(1));
      await finger.up();
      expect(toasts.isPaused, isFalse);
      await tester.pump(const Duration(seconds: 6));
      expect(toasts.visible, isEmpty);
      await tester.settle();
    });

    testWidgets('waits while the list is open', (tester) async {
      await three(tester);
      toasts.expand();
      await tester.pump(const Duration(seconds: 20));
      expect(toasts.visible, hasLength(3));
      toasts.collapse();
      await tester.pump(const Duration(seconds: 6));
      expect(toasts.visible, isEmpty);
      await tester.settle();
    });

    testWidgets('waits under a mouse, which also opens the list', (tester) async {
      await three(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Three')));
      await tester.settle();
      expect(toasts.isExpanded, isTrue);
      await mouse.moveTo(tester.getCenter(find.text('One')));
      await tester.pump(const Duration(seconds: 10));
      expect(toasts.visible, hasLength(3));
      await mouse.moveTo(Offset.zero);
      await tester.settle();
      expect(toasts.isExpanded, isFalse);
      expect(toasts.isPaused, isFalse);
    });

    testWidgets('waits while the app is in the background', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      toasts.show(const Chime(title: 'One'));
      await tester.pump();
      for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      expect(toasts.isPaused, isTrue);
      await tester.pump(const Duration(seconds: 20));
      expect(toasts.visible, hasLength(1));
      for (final state in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      expect(toasts.isPaused, isFalse);
    });

    testWidgets('waits with a screen reader on, but still makes room', (tester) async {
      await tester.pumpWidget(app(controller: toasts, media: (data) => data.copyWith(accessibleNavigation: true)));
      for (var i = 0; i < 4; i++) {
        toasts.show(Chime(title: '$i'));
      }
      await tester.pump(const Duration(seconds: 30));
      expect(toasts.visible.map((chime) => chime.title), ['1', '2', '3']);
      toasts.show(Chime(title: 'Undo me', action: ChimeAction(label: 'Undo', onPressed: () {})));
      await tester.settle();
      expect(toasts.visible.last.title, 'Undo me');
    });
  });

  group('content', () {
    testWidgets('changes in place', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      final id = toasts.show(const Chime(title: 'Saving', kind: ChimeKind.loading));
      await tester.pump(const Duration(seconds: 30));
      final before = tester.card('Saving');
      toasts.show(Chime(id: id, title: 'Saved', message: 'All 12 photos', kind: ChimeKind.success));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.card('Saved').height, greaterThan(before.height));
      final part = tester.card('Saved').height;
      await tester.settle();
      expect(tester.card('Saved').height, greaterThan(part));
      expect(find.text('Saving'), findsNothing);
      expect(toasts.visible, hasLength(1));
      await tester.pump(const Duration(seconds: 6));
      expect(toasts.visible, isEmpty);
      await tester.settle();
    });

    testWidgets('an action runs once and dismisses', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      final log = <Object>[];
      toasts.show(
        Chime(
          title: 'Deleted',
          action: ChimeAction(label: 'Undo', onPressed: () => log.add('undo')),
          onDismissed: log.add,
        ),
      );
      await tester.settle();
      expect(tester.getSize(find.ancestor(of: find.text('Undo'), matching: find.byType(GestureDetector)).first).height,
          greaterThanOrEqualTo(48));
      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.text('Undo'), warnIfMissed: false);
      await tester.settle();
      expect(log, [ChimeDismissReason.action, 'undo']);
    });

    testWidgets('an action can leave the toast up', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      toasts.show(Chime(title: 'A', action: ChimeAction(label: 'More', onPressed: () {}, dismisses: false)));
      await tester.settle();
      await tester.tap(find.text('More'));
      expect(toasts.visible, hasLength(1));
    });

    testWidgets('onTap takes the tap from the stack', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      var taps = 0;
      toasts
        ..show(const Chime(title: 'A'))
        ..show(Chime(title: 'B', onTap: () => taps++));
      await tester.settle();
      await tester.tap(find.text('B'));
      expect((taps, toasts.isExpanded), (1, false));
    });

    testWidgets('a builder draws the whole card', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      toasts.show(
        Chime(
          builder: (context, details) => ColoredBox(
            color: Colors.teal,
            child: TextButton(onPressed: details.dismiss, child: Text('Mine ${details.index} of ${details.count}')),
          ),
        ),
      );
      await tester.settle();
      await tester.tap(find.text('Mine 0 of 1'));
      expect(toasts.visible, isEmpty);
      await tester.settle();
    });

    testWidgets('styles merge from the theme, the options and the toast', (tester) async {
      late ChimeStyle style;
      await tester.pumpWidget(
        app(
          controller: toasts,
          theme: ThemeData(extensions: const [ChimeStyle(background: Color(0xFF111111), minHeight: 60, spacing: 1)]),
          options: const StackChimeOptions(style: ChimeStyle(minHeight: 70, spacing: 2)),
        ),
      );
      toasts.show(
        Chime(
          style: const ChimeStyle(spacing: 3),
          builder: (_, details) {
            style = details.style;
            return const SizedBox(height: 50);
          },
        ),
      );
      await tester.settle();
      expect((style.background, style.minHeight, style.spacing), (const Color(0xFF111111), 70.0, 3.0));
      expect(style.iconSize, ChimeStyle.light.iconSize);
    });

    testWidgets('shrinkWrap fits the words', (tester) async {
      await tester.pumpWidget(app(controller: toasts, options: const StackChimeOptions(shrinkWrap: true)));
      toasts.show(const Chime(title: 'Hi'));
      await tester.settle();
      expect(tester.card('Hi').width, lessThan(150));
      expect(tester.card('Hi').center.dx, closeTo(400, .5));
    });
  });

  group('place', () {
    testWidgets('taps around the stack reach the page, and close an open list', (tester) async {
      var taps = 0;
      await tester.pumpWidget(app(controller: toasts, onPage: () => taps++));
      toasts
        ..show(const Chime(title: 'A'))
        ..show(const Chime(title: 'B'));
      await tester.settle();
      toasts.expand();
      await tester.settle();
      await tester.tap(find.text('Page'));
      expect((taps, toasts.isExpanded), (1, false));
    });

    testWidgets('stays through page changes', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      toasts.show(const Chime(title: 'A'));
      await tester.settle();
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Next')))).ignore();
      await tester.settle();
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('A').hitTestable(), findsOneWidget);
    });

    testWidgets('keeps clear of the keyboard and the safe area', (tester) async {
      MediaQueryData media(MediaQueryData data) => data.copyWith(
            viewPadding: const EdgeInsets.only(bottom: 34),
            viewInsets: const EdgeInsets.only(bottom: 250),
          );
      await tester.pumpWidget(app(controller: toasts, media: media));
      toasts.show(const Chime(title: 'A'));
      await tester.settle();
      expect(tester.card('A').bottom, closeTo(600 - 250 - 16, .5));
      await tester.pumpWidget(
        app(controller: toasts, media: media, options: const StackChimeOptions(avoidKeyboard: false)),
      );
      await tester.settle(60);
      expect(tester.card('A').bottom, closeTo(600 - 34 - 16, .5));
    });

    testWidgets('stays on one side of a hinge', (tester) async {
      const hinge = DisplayFeature(
        bounds: Rect.fromLTRB(390, 0, 410, 600),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.unknown,
      );
      await tester.pumpWidget(app(controller: toasts, media: (data) => data.copyWith(displayFeatures: [hinge])));
      toasts.show(const Chime(title: 'A'));
      await tester.settle();
      expect(tester.card('A').right, lessThanOrEqualTo(390));
    });

    testWidgets('works in CupertinoApp and WidgetsApp', (tester) async {
      Widget host(BuildContext context, Widget? child) => StackChime(controller: toasts, child: child!);
      for (final widget in [
        CupertinoApp(builder: host, home: const SizedBox()),
        WidgetsApp(
          color: const Color(0xFF000000),
          builder: host,
          pageRouteBuilder: <T>(settings, builder) =>
              PageRouteBuilder<T>(settings: settings, pageBuilder: (context, _, __) => builder(context)),
          home: const SizedBox(),
        ),
      ]) {
        toasts.show(Chime(title: 'A', action: ChimeAction(label: 'Undo', onPressed: () {})));
        await tester.pumpWidget(widget);
        await tester.settle();
        final text = tester.renderObject<RenderParagraph>(find.text('A')).text.style!;
        expect(text.decoration, isNot(TextDecoration.underline));
        expect(tester.takeException(), isNull);
        toasts.dismissAll();
        await tester.settle();
      }
    });

    testWidgets('finds the controller from a context', (tester) async {
      await tester.pumpWidget(app());
      final context = tester.element(find.text('Page'));
      StackChime.of(context).show(const Chime(title: 'Found'));
      await tester.settle();
      expect(find.text('Found'), findsOneWidget);
      expect(StackChime.maybeOf(tester.element(find.byType(MaterialApp))), isNull);
      await tester.pump(const Duration(seconds: 6));
      await tester.settle();
    });
  });

  group('everyone', () {
    testWidgets('F8 moves focus in, Escape dismisses, and focus goes back', (tester) async {
      final page = FocusNode();
      addTearDown(page.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => StackChime(controller: toasts, child: child!),
          home: Material(child: TextField(focusNode: page)),
        ),
      );
      page.requestFocus();
      toasts
        ..show(const Chime(title: 'A'))
        ..show(const Chime(title: 'B'));
      await tester.settle();
      expect(page.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.f8);
      await tester.settle();
      expect((toasts.isExpanded, toasts.isPaused), (true, true));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.settle();
      expect(toasts.visible.single.title, 'A');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.settle();
      expect(toasts.visible, isEmpty);
      expect(page.hasFocus, isTrue);
    });

    testWidgets('the keyboard reaches and presses the action', (tester) async {
      await tester.pumpWidget(app(controller: toasts));
      var undone = 0;
      toasts.show(Chime(title: 'A', action: ChimeAction(label: 'Undo', onPressed: () => undone++)));
      await tester.settle();
      await tester.sendKeyEvent(LogicalKeyboardKey.f8);
      await tester.settle(90);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.settle(90);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.settle();
      expect(undone, 1);
    });

    testWidgets('the brightness option wins over the theme', (tester) async {
      late ChimeStyle style;
      final options = StackChimeOptions(
        brightness: Brightness.dark,
        builder: (context, details) {
          style = details.style;
          return const SizedBox(height: 60, width: 60);
        },
      );
      await tester.pumpWidget(app(controller: toasts, options: options, theme: ThemeData.light()));
      toasts.show(const Chime(title: 'A'));
      await tester.settle();
      expect(style.background, ChimeStyle.dark.background);
    });

    testWidgets('screen readers get a live region, a dismiss and a show-all action', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(app(controller: toasts));
      toasts
        ..show(const Chime(title: 'A'))
        ..show(const Chime(title: 'B', semanticLabel: 'Toast B'));
      await tester.settle();
      final node = tester.getSemantics(find.bySemanticsLabel('Toast B'));
      expect(
        node,
        containsSemantics(
          isLiveRegion: true,
          hasDismissAction: true,
          customActions: const [CustomSemanticsAction(label: 'Dismiss'), CustomSemanticsAction(label: 'Show all')],
        ),
      );
      tester.semantics.performAction(find.semantics.byLabel('Toast B'), SemanticsAction.dismiss);
      await tester.settle();
      expect(toasts.visible.single.title, 'A');
      handle.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('iOS announces each toast once, and again when its words change', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final handle = tester.ensureSemantics();
      final said = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility,
          (message) async {
        final event = message! as Map<Object?, Object?>;
        if (event['type'] == 'announce') said.add((event['data']! as Map<Object?, Object?>)['message']);
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, null),
      );
      await tester.pumpWidget(app(controller: toasts));
      final id = toasts.show(const Chime(title: 'Saving', kind: ChimeKind.loading));
      await tester.settle();
      toasts
        ..expand()
        ..show(Chime(id: id, title: 'Failed', message: 'Try again', kind: ChimeKind.error));
      await tester.settle();
      expect(said, ['Saving', 'Failed. Try again']);
      handle.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('meets the tap size, label and contrast guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(app(controller: toasts, theme: ThemeData(brightness: brightness)));
        toasts.show(
          Chime(
            title: 'Photo deleted',
            message: 'From Holidays',
            persistent: true,
            action: ChimeAction(label: 'Undo', onPressed: () {}),
          ),
        );
        await tester.settle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        toasts.dismissAll();
        await tester.settle();
      }
      handle.dispose();
    });

    testWidgets('reduced motion fades in place', (tester) async {
      await tester.pumpWidget(app(controller: toasts, media: (data) => data.copyWith(disableAnimations: true)));
      toasts.show(const Chime(title: 'A', persistent: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.card('A').bottom, closeTo(584, .5));
      toasts.show(const Chime(title: 'B', persistent: true));
      await tester.settle(300);
      toasts.expand();
      await tester.pump();
      await tester.pump();
      expect(tester.card('A').bottom, closeTo(tester.card('B').top - 8, .5));
    });

    for (final (width, scale, below) in const [(320.0, 1.3, true), (320.0, 1.0, false), (390.0, 1.3, false)]) {
      testWidgets('the button sits ${below ? 'below' : 'beside'} the text at $width, text x$scale', (tester) async {
        tester.view.physicalSize = Size(width, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          app(controller: toasts, media: (data) => data.copyWith(textScaler: TextScaler.linear(scale))),
        );
        toasts.show(
          Chime(
            title: 'Not delivered',
            message: 'We put it back',
            action: ChimeAction(label: 'View', onPressed: () {}),
          ),
        );
        await tester.settle();
        final button = tester.getTopLeft(find.text('View')).dy;
        expect(button > tester.getBottomLeft(find.text('We put it back')).dy, below);
      });
    }

    for (final size in const [Size(280, 560), Size(320, 568), Size(844, 390), Size(1280, 800)]) {
      testWidgets('fits ${size.width.toInt()}x${size.height.toInt()} at the largest text', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (final direction in TextDirection.values) {
          await tester.pumpWidget(
            app(
              controller: toasts,
              direction: direction,
              media: (data) => data.copyWith(textScaler: const TextScaler.linear(3)),
            ),
          );
          for (var i = 0; i < 3; i++) {
            toasts.show(
              Chime(
                title: 'Upload finished',
                message: 'All of your photos are safe',
                action: ChimeAction(label: 'Open the album', onPressed: () {}),
              ),
            );
          }
          await tester.settle();
          toasts.expand();
          await tester.settle();
          expect(tester.takeException(), isNull);
          toasts.dismissAll();
          await tester.settle();
        }
      });
    }
  });

  testWidgets('swapping the controller and the options keeps working', (tester) async {
    final other = StackChimeController();
    addTearDown(other.dispose);
    await three(tester);
    await tester.pumpWidget(app(controller: other));
    expect(toasts.isPaused, isTrue);
    other.show(const Chime(title: 'Other'));
    await tester.settle();
    expect(find.text('Three'), findsNothing);
    expect(find.text('Other'), findsOneWidget);
    await tester.pumpWidget(app());
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('durations and curves take the place of the spring', (tester) async {
    const motion = ChimeMotion(spring: null, enterDuration: Duration(milliseconds: 100), enterCurve: Curves.linear);
    await tester.pumpWidget(app(controller: toasts, options: const StackChimeOptions(motion: motion)));
    toasts.show(const Chime(title: 'A'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.card('A').bottom, greaterThan(600));
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.card('A').bottom, closeTo(584, .5));
  });

  testWidgets('the style replaces the icons and the close button', (tester) async {
    final controller = StackChimeController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(
        controller: controller,
        options: const StackChimeOptions(
          closeButton: ChimeCloseButton.always,
          style: ChimeStyle(icons: {ChimeKind.success: Icon(Icons.star)}, closeIcon: Icon(Icons.remove), closeSize: 30),
        ),
      ),
    );
    controller.show(
      const Chime(
        title: 'Saved',
        kind: ChimeKind.success,
        persistent: true,
        style: ChimeStyle(icons: {ChimeKind.error: Icon(Icons.bolt)}),
      ),
    );
    await tester.settle();
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(tester.getSize(find.byIcon(Icons.remove)), const Size.square(30));
    await tester.tap(find.byIcon(Icons.remove));
    await tester.settle();
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('the controller keeps working when another StackChime takes it over', (tester) async {
    final controller = StackChimeController();
    addTearDown(controller.dispose);
    for (final key in ['old', 'new']) {
      await tester.pumpWidget(KeyedSubtree(key: ValueKey(key), child: app(controller: controller)));
    }
    controller.show(const Chime(title: 'Still here'));
    await tester.settle();
    expect(find.text('Still here'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(controller.isPaused, isTrue);
  });
}

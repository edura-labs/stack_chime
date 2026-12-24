// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stack_chime/stack_chime.dart';

import 'support.dart';

void main() {
  late StackChimeController toasts;
  setUp(() => toasts = StackChimeController());

  testWidgets('waits for a host, then shows what fits and queues the rest', (tester) async {
    addTearDown(toasts.dispose);
    final shown = <String>[];
    for (var i = 0; i < 5; i++) {
      toasts.show(Chime(id: '$i', title: '$i'));
    }
    expect((toasts.visible.length, toasts.queued), (0, 5));
    await tester.pumpWidget(
      app(controller: toasts, options: StackChimeOptions(onShown: (id, _) => shown.add(id))),
    );
    expect((toasts.visible.length, toasts.queued), (3, 2));
    toasts.dismiss('0');
    expect(shown, ['0', '1', '2', '3']);
    expect(toasts.contains('4'), isTrue);
    toasts.dismissAll();
    expect((toasts.visible.length, toasts.queued), (0, 0));
    await tester.settle();
  });

  testWidgets('a full queue drops the longest wait, and dropOldest makes way', (tester) async {
    addTearDown(toasts.dispose);
    final gone = <(String, ChimeDismissReason)>[];
    void log(String id, Chime chime, ChimeDismissReason why) => gone.add((id, why));
    await tester.pumpWidget(
      app(controller: toasts, options: StackChimeOptions(maxVisible: 1, maxQueued: 1, onDismissed: log)),
    );
    for (final id in ['a', 'b', 'c']) {
      toasts.show(Chime(id: id, title: id));
    }
    expect(gone, [('b', ChimeDismissReason.overflow)]);
    await tester.pumpWidget(
      app(
        controller: toasts,
        options: StackChimeOptions(maxVisible: 1, overflow: ChimeOverflow.dropOldest, onDismissed: log),
      ),
    );
    expect(gone.last, ('a', ChimeDismissReason.overflow));
    expect(toasts.visible.single.id, 'c');
    toasts.dismissAll();
    await tester.settle();
  });

  testWidgets('the same id merges, on screen and in the queue', (tester) async {
    addTearDown(toasts.dispose);
    await tester.pumpWidget(app(controller: toasts, options: const StackChimeOptions(maxVisible: 1)));
    toasts
      ..show(const Chime(id: 'a', title: 'A'))
      ..show(const Chime(id: 'b', title: 'B'))
      ..show(const Chime(id: 'b', title: 'B2'));
    expect(toasts.queued, 1);
    toasts.dismiss('a');
    expect(toasts.visible.single.title, 'B2');
    expect(toasts.update('a', const Chime(title: 'late')), isFalse);
    toasts.dismissAll();
    await tester.settle();
  });

  testWidgets('track follows a future to its end', (tester) async {
    addTearDown(toasts.dispose);
    await tester.pumpWidget(app(controller: toasts));
    Future<int> run(Future<int> work) => toasts.track(
          work,
          loading: const Chime(id: 'job', title: 'Working'),
          success: (value) => Chime(title: 'Done $value', kind: ChimeKind.success),
          failure: (error) => Chime(title: 'Failed', message: '$error', kind: ChimeKind.error),
        );
    final good = run(Future.delayed(const Duration(seconds: 9), () => 7));
    expect(toasts.visible.single.kind, ChimeKind.loading);
    await tester.pump(const Duration(seconds: 9));
    expect(await good, 7);
    expect(toasts.visible.single.title, 'Done 7');
    await expectLater(run(Future.error('no')), throwsA('no'));
    expect(toasts.visible.single.kind, ChimeKind.error);
    toasts.dismissAll();
    await tester.settle();
  });

  testWidgets('pause keeps at least a second, and resume runs again', (tester) async {
    addTearDown(toasts.dispose);
    await tester.pumpWidget(app(controller: toasts));
    toasts.show(const Chime(title: 'A', duration: Duration(milliseconds: 100)));
    toasts.pause();
    await tester.pump(const Duration(seconds: 5));
    toasts.resume();
    await tester.pump(const Duration(milliseconds: 900));
    expect(toasts.visible, hasLength(1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(toasts.visible, isEmpty);
    await tester.settle();
  });

  testWidgets('one toast cannot open as a list', (tester) async {
    addTearDown(toasts.dispose);
    await tester.pumpWidget(app(controller: toasts));
    toasts
      ..show(const Chime(id: 'a', title: 'A'))
      ..expand();
    expect(toasts.isExpanded, isFalse);
    toasts
      ..show(const Chime(title: 'B'))
      ..expand();
    expect(toasts.isExpanded, isTrue);
    toasts.dismiss('a');
    expect((toasts.isExpanded, toasts.isPaused), (false, false));
    toasts.dismissAll();
    await tester.settle();
  });

  testWidgets('vibrates only when asked', (tester) async {
    addTearDown(toasts.dispose);
    final played = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') played.add(call.arguments);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(app(controller: toasts, options: const StackChimeOptions(maxVisible: 9)));
    toasts.show(const Chime(title: 'quiet'));
    expect(played, isEmpty);
    for (final haptic in ChimeHaptic.values) {
      toasts.show(Chime(title: haptic.name, haptic: haptic));
    }
    expect(played, hasLength(4));
    toasts.dismissAll();
    await tester.settle();
  });

  test('a disposed controller drops its toasts quietly', () {
    toasts.show(const Chime(title: 'A'));
    toasts.dispose();
    expect(toasts.visible, isEmpty);
    toasts
      ..dismiss('x')
      ..dismissAll()
      ..pause()
      ..expand();
  });

  test('copyWith and lerp keep what they are not given', () {
    const chime = Chime(id: 'a', title: 'A', message: 'M', persistent: true);
    final copy = chime.copyWith(title: 'B');
    expect((copy.id, copy.title, copy.message, copy.persistent), ('a', 'B', 'M', true));
    final half = ChimeStyle.light.lerp(ChimeStyle.dark, .5);
    expect(half.background, Color.lerp(ChimeStyle.light.background, ChimeStyle.dark.background, .5));
    expect(ChimeStyle.light.lerp(null, .5), ChimeStyle.light);
    final scheme = ChimeStyle.fromColorScheme(const ColorScheme.light());
    expect(scheme.background, const ColorScheme.light().inverseSurface);
    for (final kind in ChimeKind.values) {
      expect(ChimeStyle.dark.colorOf(kind), isNotNull);
    }
  });
}

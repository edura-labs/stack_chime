// Every Dart sample in the README, compiled. readme_test.dart checks that the two match.
// ignore_for_file: deprecated_member_use, unused_element

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stack_chime/stack_chime.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

Widget material() => MaterialApp(
      builder: (context, child) => StackChime(child: child!),
      home: const HomePage(),
    );

Widget cupertino() => CupertinoApp(
      builder: (context, child) => StackChime(child: child!),
      home: const HomePage(),
    );

Widget widgets() => WidgetsApp(
      color: const Color(0xFF1D4ED8),
      builder: (context, child) => StackChime(child: child!),
      home: const HomePage(),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, __) => builder(context),
      ),
    );

void first(BuildContext context) {
  StackChime.of(context).show(
    const Chime(title: 'Profile saved', kind: ChimeKind.success),
  );
}

final toasts = StackChimeController();

Widget contextFree() => MaterialApp(
      builder: (context, child) => StackChime(controller: toasts, child: child!),
      home: const HomePage(),
    );

void onSyncFailed() {
  toasts.show(const Chime(title: 'Sync failed', kind: ChimeKind.error));
}

Future<void> save(Future<int> upload) async {
  await toasts.track(
    upload,
    loading: const Chime(title: 'Uploading photos'),
    success: (count) => Chime(title: 'Uploaded $count photos', kind: ChimeKind.success),
    failure: (error) => const Chime(title: 'Upload failed', kind: ChimeKind.error),
  );
}

void byId() {
  toasts.show(const Chime(id: 'sync', title: 'Syncing', kind: ChimeKind.loading));
  toasts.update('sync', const Chime(title: 'All synced', kind: ChimeKind.success));
  toasts.dismiss('sync');
}

void deleteNote(void Function() restore) {
  toasts.show(
    Chime(
      title: 'Note deleted',
      action: ChimeAction(label: 'Undo', onPressed: restore),
    ),
  );
}

const top = StackChimeOptions(
  alignment: AlignmentDirectional.topEnd,
  margin: EdgeInsetsDirectional.all(24),
  maxWidth: 360,
);

const limits = StackChimeOptions(
  maxVisible: 4,
  maxQueued: 10,
  overflow: ChimeOverflow.queue,
);

final style = ChimeStyle.dark.copyWith(minHeight: 64);

void card() {
  toasts.show(
    Chime(
      semanticLabel: 'New message from Ada: Lunch at one?',
      builder: (context, details) => Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          title: const Text('Ada'),
          subtitle: const Text('Lunch at one?'),
          trailing: IconButton(
            onPressed: details.dismiss,
            icon: const Icon(Icons.close, semanticLabel: 'Dismiss'),
          ),
        ),
      ),
    ),
  );
}

ThemeData themed() => ThemeData(
      extensions: const [
        ChimeStyle(
          background: Color(0xFF0F172A),
          titleStyle: TextStyle(color: Color(0xFFF8FAFC)),
          messageStyle: TextStyle(color: Color(0xFFCBD5E1)),
          closeColor: Color(0xFFCBD5E1),
          shape: StadiumBorder(),
        ),
      ],
    );

Widget dark(ColorScheme light, ColorScheme dark) => MaterialApp(
      theme: ThemeData(colorScheme: light, extensions: [ChimeStyle.fromColorScheme(light)]),
      darkTheme: ThemeData(colorScheme: dark, extensions: [ChimeStyle.fromColorScheme(dark)]),
      builder: (context, child) => StackChime(child: child!),
      home: const HomePage(),
    );

StackChimeOptions packaged(Brightness brightness) => StackChimeOptions(
      brightness: brightness,
      style: const ChimeStyle(titleStyle: TextStyle(fontFamily: 'Inter')),
    );

const curves = StackChimeOptions(
  motion: ChimeMotion(
    spring: null,
    enterDuration: Duration(milliseconds: 250),
    enterCurve: Curves.easeOutQuart,
  ),
);

const french = StackChimeOptions(
  labels: ChimeLabels(dismiss: 'Fermer', expand: 'Tout afficher', collapse: 'Réduire'),
);

void main() {
  testWidgets('shows a toast', (tester) async {
    final toasts = StackChimeController();
    addTearDown(toasts.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => StackChime(controller: toasts, child: child!),
        home: const SizedBox(),
      ),
    );

    toasts.show(const Chime(title: 'Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });
}

void before(BuildContext context, void Function() restore) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: const Text('Note deleted'),
      action: SnackBarAction(label: 'Undo', onPressed: restore),
    ),
  );
}

void after(BuildContext context, void Function() restore) {
  StackChime.of(context).show(
    Chime(
      title: 'Note deleted',
      action: ChimeAction(label: 'Undo', onPressed: restore),
    ),
  );
}

const icons = ChimeStyle(
  icons: {
    ChimeKind.success: Icon(Icons.check_circle),
    ChimeKind.loading: SizedBox.square(dimension: 22, child: CircularProgressIndicator.adaptive(strokeWidth: 2)),
  },
  closeIcon: Icon(Icons.close),
);

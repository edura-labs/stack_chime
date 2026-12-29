// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:stack_chime/stack_chime.dart';

void main() => runApp(const ExampleApp());

/// Kept outside the widgets, so any code can show a toast without a context.
final toasts = StackChimeController();

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  bool _top = false;
  bool _dark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  bool _rtl = false;
  bool _glass = false;

  static const _frosted = ChimeStyle(
    background: Color(0x99FFFFFF),
    blur: 18,
    shape: StadiumBorder(side: BorderSide(color: Color(0x66FFFFFF))),
    titleStyle: TextStyle(color: Color(0xFF14181F)),
    messageStyle: TextStyle(color: Color(0xFF14181F)),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'stack_chime',
        theme: ThemeData(colorSchemeSeed: Colors.indigo),
        darkTheme: ThemeData(colorSchemeSeed: Colors.indigo, brightness: Brightness.dark),
        themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) => Directionality(
          textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
          child: StackChime(
            controller: toasts,
            options: StackChimeOptions(
              alignment: _top ? AlignmentDirectional.topCenter : AlignmentDirectional.bottomCenter,
              haptic: ChimeHaptic.light,
              style: _glass && !_dark ? _frosted : null,
            ),
            child: child!,
          ),
        ),
        home: Scaffold(
          appBar: AppBar(title: const Text('stack_chime')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 240),
            children: [
              for (final (title, detail, run) in _demos)
                ListTile(title: Text(title), subtitle: Text(detail), onTap: run),
              const Divider(),
              SwitchListTile(
                  title: const Text('At the top'), value: _top, onChanged: (on) => setState(() => _top = on)),
              SwitchListTile(title: const Text('Dark'), value: _dark, onChanged: (on) => setState(() => _dark = on)),
              SwitchListTile(
                title: const Text('Right to left'),
                value: _rtl,
                onChanged: (on) => setState(() => _rtl = on),
              ),
              SwitchListTile(
                title: const Text('Frosted glass (light only)'),
                value: _glass,
                onChanged: (on) => setState(() => _glass = on),
              ),
            ],
          ),
        ),
      );
}

final _demos = <(String, String, VoidCallback)>[
  (
    'Success',
    'Leaves after five seconds',
    () => toasts.show(const Chime(title: 'Profile saved', kind: ChimeKind.success)),
  ),
  (
    'Three at once',
    'Tap or drag the stack to open it',
    () {
      toasts
        ..show(const Chime(title: 'Ada joined the call'))
        ..show(const Chime(title: 'Battery at 10%', message: 'Plug in soon.', kind: ChimeKind.warning))
        ..show(const Chime(title: 'Backup finished', message: '248 photos', kind: ChimeKind.success));
    },
  ),
  (
    'Undo',
    'A button on the toast',
    () => toasts.show(
          Chime(
            title: 'Note deleted',
            action: ChimeAction(
              label: 'Undo',
              onPressed: () => toasts.show(const Chime(title: 'Note restored', kind: ChimeKind.success)),
            ),
          ),
        ),
  ),
  (
    'Loading to success',
    'The same toast changes in place',
    () => toasts.track(
          Future<int>.delayed(const Duration(seconds: 2), () => 12),
          loading: const Chime(title: 'Uploading photos'),
          success: (count) => Chime(title: 'Uploaded', message: '$count photos', kind: ChimeKind.success),
          failure: (_) => const Chime(title: 'Upload failed', kind: ChimeKind.error),
        ),
  ),
  (
    'Stays until dismissed',
    'An error that needs reading',
    () => toasts.show(
          const Chime(
            id: 'offline',
            title: "You're offline",
            message: 'Changes will sync when you reconnect.',
            kind: ChimeKind.error,
            persistent: true,
          ),
        ),
  ),
  (
    'Custom card',
    'Your own widget, still stacked and swiped',
    () => toasts.show(
          Chime(
            semanticLabel: 'New message from Ada: Lunch at one?',
            builder: (context, details) => Card(
              margin: EdgeInsets.zero,
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                leading: const CircleAvatar(child: Text('A')),
                title: const Text('Ada'),
                subtitle: const Text('Lunch at one?'),
                trailing: IconButton(
                  onPressed: details.dismiss,
                  icon: const Icon(Icons.close, semanticLabel: 'Dismiss'),
                ),
              ),
            ),
          ),
        ),
  ),
  ('Dismiss all', 'Clears the screen and the queue', () => toasts.dismissAll()),
];

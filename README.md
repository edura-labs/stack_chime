# stack_chime

Stacking toast notifications for Flutter. Expand, swipe, pause and update them in place, with full control over layout,
motion and theming.

[![CI](https://github.com/edura-labs/stack_chime/actions/workflows/ci.yml/badge.svg)](https://github.com/edura-labs/stack_chime/actions/workflows/ci.yml)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](https://github.com/edura-labs/stack_chime/blob/main/LICENSE)

| Stack and open | Swipe away | Update in place |
| --- | --- | --- |
| <img alt="Three toasts stack up, then a drag opens them into a list" width="240" src="https://raw.githubusercontent.com/edura-labs/stack_chime/main/doc/stack_light.webp"> | <img alt="Each toast is swiped to the side and the next one comes forward" width="240" src="https://raw.githubusercontent.com/edura-labs/stack_chime/main/doc/swipe_light.webp"> | <img alt="A loading toast turns into a success toast" width="240" src="https://raw.githubusercontent.com/edura-labs/stack_chime/main/doc/update_light.webp"> |
| <img alt="Three toasts stack up, then a drag opens them into a list, in dark mode" width="240" src="https://raw.githubusercontent.com/edura-labs/stack_chime/main/doc/stack_dark.webp"> | <img alt="Each toast is swiped to the side and the next one comes forward, in dark mode" width="240" src="https://raw.githubusercontent.com/edura-labs/stack_chime/main/doc/swipe_dark.webp"> | <img alt="A loading toast turns into a success toast, in dark mode" width="240" src="https://raw.githubusercontent.com/edura-labs/stack_chime/main/doc/update_dark.webp"> |

- [Features](#features)
- [Platforms and versions](#platforms-and-versions)
- [Install](#install)
- [Quick start](#quick-start)
- [Recipes](#recipes)
- [Options](#options)
- [Accessibility](#accessibility)
- [Performance](#performance)
- [Testing your app](#testing-your-app)
- [Troubleshooting](#troubleshooting)
- [Moving from SnackBar](#moving-from-snackbar)
- [Contributing](#contributing)

## Features

- **Stacks in depth.** A new toast pushes older ones back. Tap, drag or hover to open them into a list.
- **Swipe to dismiss**, in the directions you allow. The next card moves up as the first one leaves.
- **Timers that wait.** A toast doesn't time out while someone touches it, focuses it or hovers over it, while the list is
  open, while a screen reader is on, or while the app is in the background.
- **Updates in place.** Reuse an id, or follow a `Future` from loading to its result.
- **A limit and a queue**, so a burst of toasts never fills the screen.
- **Your look.** Set colours, shape, shadow, blur, icons, text, spacing and motion for the app or for one toast, or build
  the whole card.
- **Survives navigation**, and never blocks taps on the page around it.
- **No dependencies** besides Flutter.

## Platforms and versions

Android, iOS, web (JavaScript and WebAssembly), macOS, Windows and Linux. It is pure Dart, with no native code.

Needs Flutter 3.27 and Dart 3.6 or later.

## Install

```sh
flutter pub add stack_chime
```

To use it straight from GitHub instead:

```yaml
dependencies:
  stack_chime:
    git:
      url: https://github.com/edura-labs/stack_chime.git
```

## Quick start

Put one `StackChime` in your app's `builder`. It then sits above the navigator, so toasts stay up when the page changes.

**MaterialApp**

```dart
MaterialApp(
  builder: (context, child) => StackChime(child: child!),
  home: const HomePage(),
);
```

**CupertinoApp**

```dart
CupertinoApp(
  builder: (context, child) => StackChime(child: child!),
  home: const HomePage(),
);
```

**WidgetsApp**

```dart
WidgetsApp(
  color: const Color(0xFF1D4ED8),
  builder: (context, child) => StackChime(child: child!),
  home: const HomePage(),
  pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, _, __) => builder(context),
  ),
);
```

Then show a toast from any page:

```dart
StackChime.of(context).show(
  const Chime(title: 'Profile saved', kind: ChimeKind.success),
);
```

## Recipes

### Use it without a context

Keep a controller of your own and call it from anywhere, such as a service or a view model.

```dart
final toasts = StackChimeController();
```

```dart
MaterialApp(
  builder: (context, child) => StackChime(controller: toasts, child: child!),
  home: const HomePage(),
);
```

```dart
toasts.show(const Chime(title: 'Sync failed', kind: ChimeKind.error));
```

Toasts shown before the first frame wait until `StackChime` is on screen.

With a context, `StackChime.of(context)` returns the nearest controller. `StackChime.maybeOf(context)` returns null when
there is none.

### Loading to success

`track` follows a future with one toast. It returns the future's own result, and passes its error on.

```dart
await toasts.track(
  upload,
  loading: const Chime(title: 'Uploading photos'),
  success: (count) => Chime(title: 'Uploaded $count photos', kind: ChimeKind.success),
  failure: (error) => const Chime(title: 'Upload failed', kind: ChimeKind.error),
);
```

Or change a toast yourself, by its id. `show` with an id that is already up also updates that toast, so repeated events
don't pile up.

```dart
toasts.show(const Chime(id: 'sync', title: 'Syncing', kind: ChimeKind.loading));
toasts.update('sync', const Chime(title: 'All synced', kind: ChimeKind.success));
toasts.dismiss('sync');
```

### Undo

```dart
toasts.show(
  Chime(
    title: 'Note deleted',
    action: ChimeAction(label: 'Undo', onPressed: restore),
  ),
);
```

### Position

```dart
const top = StackChimeOptions(
  alignment: AlignmentDirectional.topEnd,
  margin: EdgeInsetsDirectional.all(24),
  maxWidth: 360,
);
```

Pass it as `StackChime(options: top, child: child!)`. You can change the options at any time.

### Limits and the queue

Three toasts show at once. Later ones wait, and appear as places free up. With `ChimeOverflow.dropOldest` they take the
oldest toast's place instead.

```dart
const limits = StackChimeOptions(
  maxVisible: 4,
  maxQueued: 10,
  overflow: ChimeOverflow.queue,
);
```

### A card of your own

The builder replaces the whole card. Stacking, swiping and timers still work. Give it a `semanticLabel` so screen readers
know what it says.

```dart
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
```

To use one card for every toast, set `StackChimeOptions.builder`.

The builder's `ChimeDetails` carries `id`, `chime`, `controller`, `style`, `index`, `count` and `isExpanded`.

### Theming

`ChimeStyle` is a theme extension. Set only what you want to change.

```dart
ThemeData(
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
```

Styles merge in this order, and later ones win: the light or dark default, your theme, `StackChimeOptions.style`, then
`Chime.style`. Without a Material theme, use `StackChimeOptions.style`.

### Dark mode

The defaults follow your app's brightness, so you don't have to do anything. To match your colour scheme in both:

```dart
MaterialApp(
  theme: ThemeData(colorScheme: light, extensions: [ChimeStyle.fromColorScheme(light)]),
  darkTheme: ThemeData(colorScheme: dark, extensions: [ChimeStyle.fromColorScheme(dark)]),
  builder: (context, child) => StackChime(child: child!),
  home: const HomePage(),
);
```

### With material_ui or cupertino_ui

Newer Flutter versions move Material and Cupertino into packages of their own. Toasts work under those apps too, but this
package reads only the themes that ship with Flutter. Pass the look through the options instead:

```dart
StackChimeOptions packaged(Brightness brightness) => StackChimeOptions(
  brightness: brightness,
  style: const ChimeStyle(titleStyle: TextStyle(fontFamily: 'Inter')),
);
```

### Your own icons

Set them once for every toast. An `Icon` gets the colour of the kind and the `iconSize`. Here the spinner follows the
platform:

```dart
const icons = ChimeStyle(
  icons: {
    ChimeKind.success: Icon(Icons.check_circle),
    ChimeKind.loading: SizedBox.square(dimension: 22, child: CircularProgressIndicator.adaptive(strokeWidth: 2)),
  },
  closeIcon: Icon(Icons.close),
);
```

### Motion

Cards move on a spring. Use another `SpringDescription`, or set it to null to use durations and curves.

```dart
const curves = StackChimeOptions(
  motion: ChimeMotion(
    spring: null,
    enterDuration: Duration(milliseconds: 250),
    enterCurve: Curves.easeOutQuart,
  ),
);
```

## Options

### Chime

One toast. Give it a title, a message or a builder.

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `id` | `String?` | made for you | Showing or updating the same id changes that toast in place |
| `title` | `String?` | none | The main line |
| `message` | `String?` | none | A line below the title |
| `kind` | `ChimeKind` | `info` | `info`, `success`, `warning`, `error` or `loading`. Sets the icon and its colour. `loading` never times out |
| `icon` | `Widget?` | from `kind` | Replaces the icon |
| `showIcon` | `bool` | `true` | Whether there is an icon |
| `action` | `ChimeAction?` | none | A button: `label`, `onPressed`, and `dismisses` (default `true`) |
| `duration` | `Duration?` | from the options | How long it stays |
| `persistent` | `bool` | `false` | Stays until dismissed |
| `haptic` | `ChimeHaptic?` | from the options | The vibration as it appears |
| `style` | `ChimeStyle?` | none | Overrides parts of the style |
| `builder` | `ChimeBuilder?` | from the options | Builds the whole card |
| `semanticLabel` | `String?` | title and message | What screen readers say |
| `onTap` | `VoidCallback?` | none | Runs on a tap, in place of opening the stack |
| `onDismissed` | `ValueChanged<ChimeDismissReason>?` | none | Runs once, with the reason: `timeout`, `swipe`, `action`, `close`, `code` or `overflow` |

### StackChime

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `controller` | `StackChimeController?` | made for you | Shows the toasts. You dispose one that you pass in |
| `options` | `StackChimeOptions` | see below | Behaviour and layout |
| `focusShortcut` | `ShortcutActivator?` | F8 | Moves keyboard focus into the stack and back. Null turns it off |

### StackChimeOptions

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `alignment` | `AlignmentDirectional` | `bottomCenter` | Where the stack sits. A negative y is the top, anything else the bottom |
| `margin` | `EdgeInsetsGeometry` | 16 on every side | Space around the stack, inside the safe area |
| `maxWidth` | `double` | `440` | The widest a toast can be |
| `shrinkWrap` | `bool` | `false` | Makes a toast only as wide as its content |
| `useSafeArea` | `bool` | `true` | Keeps clear of notches and system bars |
| `avoidKeyboard` | `bool` | `true` | Moves above the on-screen keyboard |
| `maxVisible` | `int` | `3` | The most toasts on screen |
| `maxQueued` | `int` | `20` | The most toasts waiting. When full, the longest wait is dropped |
| `overflow` | `ChimeOverflow` | `queue` | `queue` waits, `dropOldest` makes room |
| `order` | `ChimeOrder` | `newestInFront` | Or `oldestInFront` |
| `duration` | `Duration` | 5 seconds | How long a toast stays |
| `actionDuration` | `Duration` | 10 seconds | How long a toast with an action stays |
| `peek` | `double` | `10` | How far each card shows behind the front one |
| `scaleStep` | `double` | `0.05` | How much smaller each card is than the one in front |
| `gap` | `double` | `8` | Space between toasts in the open list |
| `swipes` | `Set<ChimeSwipe>` | `start`, `end`, `edge` | The directions that dismiss. Empty turns swiping off |
| `swipeThreshold` | `double` | `0.35` | The share of the card a slow swipe must cover |
| `swipeVelocity` | `double` | `700` | The speed that dismisses at any distance |
| `expandOnTap` | `bool` | `true` | A tap opens and closes the stack |
| `expandOnDrag` | `bool` | `true` | Dragging away from the edge opens the stack |
| `expandOnHover` | `bool` | `true` | A mouse over the stack opens it |
| `collapseOnTapOutside` | `bool` | `true` | A tap elsewhere closes the list, and still reaches the page |
| `closeButton` | `ChimeCloseButton` | `auto` | `auto` shows it in open lists, on toasts that never time out, and for screen readers and keyboards. Or `always`, `never` |
| `haptic` | `ChimeHaptic` | `none` | `none`, `selection`, `light`, `medium` or `heavy` |
| `motion` | `ChimeMotion` | see below | Spring, durations and curves |
| `labels` | `ChimeLabels` | English | Words for screen readers |
| `brightness` | `Brightness?` | your theme's, then the device's | Picks the light or dark default style |
| `style` | `ChimeStyle?` | none | Overrides parts of the theme's style |
| `builder` | `ChimeBuilder?` | none | Builds every card that has no builder of its own |
| `onShown` | `void Function(String id, Chime chime)?` | none | Runs when a toast reaches the screen |
| `onDismissed` | `void Function(String id, Chime chime, ChimeDismissReason reason)?` | none | Runs once when any toast goes away |

### ChimeMotion

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `spring` | `SpringDescription?` | `ChimeMotion.defaultSpring`: mass 1, stiffness 420, damping 36 | Moves cards in, open, closed and back. Null uses the values below |
| `enterDuration`, `enterCurve` | `Duration`, `Curve` | 360 ms, `easeOutCubic` | Entering, without a spring |
| `moveDuration`, `moveCurve` | `Duration`, `Curve` | 300 ms, `easeInOutCubic` | Opening, closing and settling, without a spring |
| `exitDuration`, `exitCurve` | `Duration`, `Curve` | 200 ms, `easeIn` | Leaving, always |

### ChimeStyle

The defaults below are for light mode. `ChimeStyle.dark` has its own colours and shadow.

`Chime` and `ChimeStyle` have `copyWith`, to change a few values and keep the rest:

```dart
final style = ChimeStyle.dark.copyWith(minHeight: 64);
```

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `background` | `Color?` | white | The card's fill |
| `gradient` | `Gradient?` | none | Replaces the fill |
| `shape` | `ShapeBorder?` | 16 radius, thin border | Any shape, with its border |
| `shadows` | `List<BoxShadow>?` | two soft shadows | Drawn only outside the card, so see-through cards stay clear |
| `blur` | `double?` | `0` | Blurs the page behind the card. Use it with a see-through fill |
| `padding` | `EdgeInsetsGeometry?` | 16 across, 14 down | Space inside the card |
| `spacing` | `double?` | `12` | Space between the icon and the text |
| `textSpacing` | `double?` | `2` | Space between the title and the message |
| `minHeight` | `double?` | `52` | The shortest a card can be |
| `iconSize` | `double?` | `22` | The icon's size |
| `icons` | `Map<ChimeKind, Widget>?` | drawn for you | Your own icon for any kind |
| `titleStyle`, `messageStyle`, `actionStyle` | `TextStyle?` | 15, 14 and 15 point | Merged with your app's text style |
| `infoColor`, `successColor`, `warningColor`, `errorColor`, `loadingColor` | `Color?` | one each | The icon's colour for each kind |
| `closeColor`, `closeSize` | `Color?`, `double?` | grey, `18` | The cross on the close button |
| `closeIcon` | `Widget?` | drawn for you | Your own icon for the close button |
| `focusColor` | `Color?` | blue | The ring around whatever has keyboard focus |

### StackChimeController

| Member | What it does |
| --- | --- |
| `show(chime)` | Shows or queues a toast and returns its id |
| `update(id, chime)` | Changes a toast. Returns false if it has gone |
| `track(future, ...)` | Follows a future with one toast |
| `dismiss(id)`, `dismissAll()` | Removes one toast, or all of them and the queue |
| `expand()`, `collapse()` | Opens and closes the stack |
| `pause()`, `resume()` | Holds every timer, such as during a checkout |
| `visible`, `queued`, `contains(id)`, `isExpanded`, `isPaused` | What is going on now. The controller is a `ChangeNotifier`, so you can listen to it |

## Accessibility

- Each toast is announced once, and again only when its words change. Focus never moves by itself.
- Toasts don't time out while a screen reader is on. If more are waiting, the oldest still makes room.
- Screen readers get Dismiss and Show all actions on the card.
- With a keyboard, F8 moves into the stack and back, Tab moves through it and Escape dismisses the focused toast.
- Buttons are at least 48 by 48. The default colours meet WCAG AA contrast in light and dark mode.
- Large text wraps, and the buttons move below it, sooner on a narrow screen. A list taller than the screen scrolls.
- Layout and swipes follow right-to-left text.
- With reduced motion on, cards fade in place. Nothing slides, springs or spins.

Translate the words that screen readers hear:

```dart
const french = StackChimeOptions(
  labels: ChimeLabels(dismiss: 'Fermer', expand: 'Tout afficher', collapse: 'Réduire'),
);
```

A toast is easy to miss. Don't make one the only sign of something important: show it on the page as well.

## Performance

- Moving cards only lays out and paints the toast layer. Your widgets don't rebuild, and neither do the cards.
- Nothing runs while the stack is still, apart from the spinner on a loading toast.
- `blur` is the costly option. Leave it at 0 on low-end phones, or while a long list scrolls behind the toasts.

## Testing your app

Timers and animations run on the test's own clock, so `pump` moves them on.

```dart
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
```

`pumpAndSettle` never settles while a loading toast is up, because its spinner keeps turning. Use `pump` with a duration.

## Troubleshooting

**`StackChime.of` can't find a StackChime.** The context is above it. Put `StackChime` in the app's `builder`, not around
the app, and use a context from a page.

**Nothing shows.** Check that the controller you call is the one you passed to `StackChime`.

**A toast won't leave.** Something is holding its timer: an open list, a mouse, focus, a screen reader, or `pause()`.
`controller.isPaused` tells you. Loading and `persistent` toasts stay until you change or dismiss them.

**"No Overlay widget found" in a custom card.** Toasts sit above the navigator, so widgets that open an overlay, such as
`Tooltip` and `DropdownButton`, don't work inside them. Use a `semanticLabel` in place of a tooltip.

**"No Material widget found" in a custom card.** Wrap the card in a `Material` or a `Card`.

## Moving from SnackBar

```dart
ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(
    content: const Text('Note deleted'),
    action: SnackBarAction(label: 'Undo', onPressed: restore),
  ),
);
```

becomes

```dart
StackChime.of(context).show(
  Chime(
    title: 'Note deleted',
    action: ChimeAction(label: 'Undo', onPressed: restore),
  ),
);
```

| SnackBar | stack_chime |
| --- | --- |
| `hideCurrentSnackBar()` | `dismiss(id)` |
| `clearSnackBars()` | `dismissAll()` |
| `duration` | `duration`, on the toast or in the options |
| `SnackBarThemeData` | `ChimeStyle` in your theme's extensions |
| `behavior: SnackBarBehavior.floating` | always floating |
| `controller.closed` | `onDismissed` |

A snack bar shows one message at a time and belongs to a `Scaffold`. Toasts stack and belong to the app, so a bottom
navigation bar doesn't move them. Add its height to `margin` if you want them above it.

## Contributing

Bug reports and pull requests are welcome on [GitHub](https://github.com/edura-labs/stack_chime/issues). Before you open
one:

```sh
dart format .
flutter analyze
flutter test
```

Golden pictures are compared on macOS only. After a change to the look, run
`flutter test --update-goldens test/golden_test.dart` and check each picture. To redraw the previews above, run
`flutter test tool/preview_test.dart && sh tool/preview.sh`.

## Licence

[MIT](https://github.com/edura-labs/stack_chime/blob/main/LICENSE)

## 0.2.0

- `ChimeStyle` takes `icons` by kind, `closeIcon`, `closeSize` and `textSpacing`.
- Fixed: no toast showed after one `StackChime` was replaced by another with the same controller.
- The README shows recordings from the iPhone simulator, in light and dark mode.

## 0.1.0

First release.

- Toasts stack in depth, open into a list on a tap, a drag or a mouse over them, and close again.
- Swipe to dismiss in the directions you choose.
- Timers wait while a toast is touched, focused or under a mouse, while the list is open, while a screen reader is on and
  while the app is in the background.
- Update a toast in place by id, or follow a future from loading to its result.
- Queue or drop toasts past a limit.
- Style through a theme extension, per app or per toast, or build the whole card yourself.
- Buttons move below the text when large text or a narrow screen leaves too little room beside it.
- Works under MaterialApp, CupertinoApp and WidgetsApp, on every Flutter platform.

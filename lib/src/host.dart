part of '../stack_chime.dart';

/// Shows toasts above [child].
///
/// Put it above the navigator, in the `builder` of `MaterialApp`, `CupertinoApp` or `WidgetsApp`, so toasts stay
/// through page changes:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => StackChime(child: child!),
/// )
/// ```
class StackChime extends StatefulWidget {
  /// Creates a host. It makes its own controller when [controller] is null.
  const StackChime({
    super.key,
    this.controller,
    this.options = const StackChimeOptions(),
    this.focusShortcut = const SingleActivator(LogicalKeyboardKey.f8),
    required this.child,
  });

  /// Shows the toasts. You dispose one that you pass in.
  final StackChimeController? controller;

  /// How the stack behaves and where it sits.
  final StackChimeOptions options;

  /// Moves keyboard focus to the front toast, and back again. Set it to null for no shortcut.
  final ShortcutActivator? focusShortcut;

  /// Your app.
  final Widget child;

  /// The controller of the nearest [StackChime] above [context].
  static StackChimeController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'There is no StackChime above this context. Put one in your app\'s builder.');
    return controller!;
  }

  /// The controller of the nearest [StackChime] above [context], or null.
  static StackChimeController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Scope>()?.controller;

  @override
  State<StackChime> createState() => _StackChimeState();
}

class _Scope extends InheritedWidget {
  const _Scope({required this.controller, required super.child});

  final StackChimeController controller;

  @override
  bool updateShouldNotify(_Scope old) => old.controller != controller;
}

class _StackChimeState extends State<StackChime> with TickerProviderStateMixin {
  final _layoutKey = GlobalKey();
  final _scope = FocusScopeNode(debugLabel: 'StackChime');
  final _slots = <_Slot>[];
  final _said = Expando<Object>();
  final _touches = <int>{};
  late final _Stage _stage;
  late final AppLifecycleListener _lifecycle;
  StackChimeController? _own;
  late StackChimeController _controller;
  FocusNode? _focusBefore;
  Timer? _hoverEnd;
  bool _hovered = false;
  bool _openedByHover = false;
  bool _reduce = false;
  bool _top = false;
  bool _rtl = false;
  double _dragOpen = 0;

  StackChimeOptions get _options => widget.options;

  @override
  void initState() {
    super.initState();
    _stage = _Stage(this);
    _controller = widget.controller ?? (_own = StackChimeController());
    _controller
      ..addListener(_sync)
      .._attach(this, _options);
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) => _controller._hold(
        _Hold.background,
        state == AppLifecycleState.hidden || state == AppLifecycleState.paused,
      ),
    );
    HardwareKeyboard.instance.addHandler(_onKey);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _scope.addListener(_onFocus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _controller._hold(_Hold.assistive, MediaQuery.maybeAccessibleNavigationOf(context) ?? false);
    _rtl = Directionality.of(context) == TextDirection.rtl;
    _merge();
  }

  @override
  void didUpdateWidget(StackChime old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      _controller
        ..removeListener(_sync)
        .._detach(this);
      final gone = _slots.toList();
      SchedulerBinding.instance.addPostFrameCallback((_) {
        for (final slot in gone) {
          slot.dispose();
        }
      });
      _slots.clear();
      _touches.clear();
      _openTarget = 0;
      _stage.expansion.value = 0;
      final previous = _own;
      _own = widget.controller == null ? StackChimeController() : null;
      previous?.dispose();
      _controller = (widget.controller ?? _own!)..addListener(_sync);
      _controller._hold(_Hold.assistive, MediaQuery.maybeAccessibleNavigationOf(context) ?? false);
    }
    if (old.controller != widget.controller || old.options != _options) {
      _controller._attach(this, _options);
      _merge();
    }
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    HardwareKeyboard.instance.removeHandler(_onKey);
    _hoverEnd?.cancel();
    _lifecycle.dispose();
    _controller
      ..removeListener(_sync)
      .._detach(this);
    _own?.dispose();
    for (final slot in _slots) {
      slot.dispose();
    }
    _stage.dispose();
    _scope.dispose();
    super.dispose();
  }

  // Keeping the cards in step with the controller.

  void _sync() {
    if (!mounted) return;
    // A toast can be shown while the app is building.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _sync());
      return;
    }
    setState(_merge);
  }

  void _merge() {
    final active = _controller._active;
    var lostFocus = false;
    for (final slot in _slots) {
      if (slot.leaving || active.contains(slot.entry)) continue;
      lostFocus |= slot.focus.hasFocus;
      _leave(slot);
    }
    for (final entry in active) {
      if (_slots.any((slot) => slot.entry == entry)) continue;
      final slot = _Slot(entry, this);
      slot.motion.addListener(_stage.tick);
      slot.resize.duration = _options.motion.moveDuration;
      _options.order == ChimeOrder.newestInFront ? _slots.insert(0, slot) : _slots.add(slot);
      _run(slot.presence, 1, _options.motion.enterDuration, _options.motion.enterCurve);
    }
    for (final slot in _slots) {
      if (!slot.leaving) _announce(slot.entry);
    }
    if (_slots.where((slot) => !slot.leaving).isEmpty) _touches.clear();
    _controller._hold(_Hold.touch, _touches.isNotEmpty);
    final target = _controller.isExpanded ? 1.0 : 0.0;
    if (_touches.isEmpty || _dragOpen == 0) _openTo(target);
    if (!_controller.isExpanded) _openedByHover = false;
    if (lostFocus) _focusNext();
  }

  double _openTarget = 0;

  void _openTo(double target, {double velocity = 0, bool force = false}) {
    if (_openTarget == target && !force) return;
    _openTarget = target;
    _stage.scroll = null;
    if (_reduce) {
      _stage.expansion.value = target;
    } else {
      _run(_stage.expansion, target, _options.motion.moveDuration, _options.motion.moveCurve, velocity: velocity);
    }
  }

  void _run(AnimationController value, double target, Duration duration, Curve curve, {double velocity = 0}) {
    final spring = _options.motion.spring;
    if (_reduce) {
      unawaited(value.animateTo(target, duration: const Duration(milliseconds: 120)));
    } else if (spring != null) {
      unawaited(value.animateWith(SpringSimulation(spring, value.value, target, velocity)));
    } else {
      unawaited(value.animateTo(target, duration: duration, curve: curve));
    }
  }

  void _leave(_Slot slot) {
    slot.leaving = true;
    final motion = _options.motion;
    final TickerFuture done;
    if (!_reduce && slot.dx.value.abs() > 1) {
      // Its size can't be read here: letting go moves the card, which marks the layout dirty.
      final box = _layoutKey.currentContext?.findRenderObject() as RenderBox?;
      final width = (box?.constraints.maxWidth ?? 1000) + 40;
      done = slot.dx.animateTo(slot.dx.value.sign * width, duration: motion.exitDuration, curve: Curves.easeOut);
    } else if (!_reduce && slot.dy.value > 1) {
      done = slot.dy.animateTo(slot.size.height + 160, duration: motion.exitDuration, curve: Curves.easeOut);
    } else {
      done = slot.presence.animateTo(
        0,
        duration: _reduce ? const Duration(milliseconds: 120) : motion.exitDuration,
        curve: motion.exitCurve,
      );
    }
    done.whenCompleteOrCancel(() {
      if (!mounted || !_slots.contains(slot)) return;
      setState(() => _slots.remove(slot));
      // The card is still in the tree until this frame is built.
      SchedulerBinding.instance.addPostFrameCallback((_) => slot.dispose());
    });
  }

  void _announce(_Entry entry) {
    final chime = entry.chime;
    final words = chime.semanticLabel ?? [chime.title, chime.message].nonNulls.join('. ');
    if (_said[entry] == words || words.isEmpty) return;
    _said[entry] = words;
    // Android and browsers read the card itself, because it is a live region.
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.android) return;
    final view = View.maybeOf(context);
    if (view == null || !SemanticsBinding.instance.semanticsEnabled) return;
    unawaited(
      SystemChannels.accessibility.send(<String, Object>{
        'type': 'announce',
        'data': <String, Object>{
          'viewId': view.viewId,
          'message': words,
          'textDirection': Directionality.of(context).index,
          if (chime.kind == ChimeKind.error) 'assertiveness': 1,
        },
      }),
    );
  }

  // Focus and keys.

  Iterable<_Slot> get _here => _slots.where((slot) => !slot.leaving);

  void _onFocus() {
    if (!mounted) return;
    final focused = _scope.hasFocus;
    final byKeys = focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    _controller._hold(_Hold.focus, focused);
    if (byKeys) _controller.expand();
  }

  bool _onKey(KeyEvent event) {
    final shortcut = widget.focusShortcut;
    if (shortcut == null || _here.isEmpty || !shortcut.accepts(event, HardwareKeyboard.instance)) return false;
    if (_scope.hasFocus) {
      _restoreFocus();
    } else {
      _focusBefore = FocusManager.instance.primaryFocus;
      _here.first.focus.requestFocus();
    }
    return true;
  }

  KeyEventResult _onCardKey(_Slot slot, KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
    _controller._remove(slot.entry.id, ChimeDismissReason.close);
    return KeyEventResult.handled;
  }

  void _focusNext() => _here.isEmpty ? _restoreFocus() : _here.first.focus.requestFocus();

  void _restoreFocus() {
    _scope.unfocus();
    if (_focusBefore?.context != null) _focusBefore!.requestFocus();
    _focusBefore = null;
    _controller.collapse();
  }

  // Touch and mouse.

  void _onPointer(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (_touches.remove(event.pointer) && _touches.isEmpty) _controller._hold(_Hold.touch, false);
      return;
    }
    if (event is! PointerDownEvent) return;
    final box = _layoutKey.currentContext?.findRenderObject() as _RenderStack?;
    if (box == null || !box.hasSize) return;
    final inside = box.hitTestChildren(BoxHitTestResult(), position: box.globalToLocal(event.position));
    if (inside) {
      _touches.add(event.pointer);
      _controller._hold(_Hold.touch, true);
    } else if (_options.collapseOnTapOutside && _controller.isExpanded) {
      _controller.collapse();
    }
  }

  void _onHover(bool inside) {
    _hovered = inside;
    _hoverEnd?.cancel();
    if (inside) {
      _controller._hold(_Hold.hover, true);
      if (_options.expandOnHover && !_controller.isExpanded) {
        _controller.expand();
        _openedByHover = _controller.isExpanded;
      }
      return;
    }
    // The mouse crosses gaps on its way between cards.
    _hoverEnd = Timer(const Duration(milliseconds: 200), () {
      if (!mounted || _hovered) return;
      _controller._hold(_Hold.hover, false);
      if (_openedByHover) _controller.collapse();
    });
  }

  void _onTap(_Slot slot) {
    final open = _controller.isExpanded;
    if (slot.entry.chime.onTap != null && (open || slot == _here.firstOrNull)) {
      slot.entry.chime.onTap!();
    } else if (_options.expandOnTap) {
      open ? _controller.collapse() : _controller.expand();
      _openedByHover = false;
    }
  }

  /// In a closed stack every drag moves the front card.
  _Slot _dragged(_Slot slot) => _controller.isExpanded ? slot : _here.firstOrNull ?? slot;

  bool _allows(double dx) => _options.swipes.contains((dx < 0) != _rtl ? ChimeSwipe.start : ChimeSwipe.end);

  void _dragX(_Slot slot, DragUpdateDetails details) {
    final value = slot.dx.value + details.primaryDelta!;
    slot.dx.value = _allows(value) ? value : slot.dx.value + details.primaryDelta! * .2;
  }

  void _endX(_Slot slot, double velocity) {
    if (slot.leaving) return;
    final x = slot.dx.value;
    final flung = velocity.abs() > _options.swipeVelocity && velocity.sign == x.sign;
    if (x != 0 && _allows(x) && (flung || x.abs() > slot.size.width * _options.swipeThreshold)) {
      _controller._remove(slot.entry.id, ChimeDismissReason.swipe);
    } else {
      _settle(slot.dx, velocity);
    }
  }

  void _settle(AnimationController value, double velocity) => _reduce
      ? value.value = 0
      : _run(value, 0, _options.motion.moveDuration, _options.motion.moveCurve, velocity: velocity);

  void _dragY(_Slot slot, DragUpdateDetails details) {
    final towardsEdge = _top ? -details.primaryDelta! : details.primaryDelta!;
    if (_stage.maxScroll > 0) {
      final from = _stage.scroll ?? (!_top && !_controller.isExpanded ? _stage.maxScroll : 0);
      _stage
        ..scroll = clampDouble(from + towardsEdge, 0, _stage.maxScroll)
        ..tick();
      return;
    }
    final open = _controller.isExpanded;
    final canOpen = _options.expandOnDrag && _here.length > 1;
    if ((open || slot.dy.value <= 0) && canOpen && (open || towardsEdge < 0 || _dragOpen > 0)) {
      _dragOpen += -towardsEdge;
      if (!_reduce) _stage.expansion.value = clampDouble((open ? 1 : 0) + _dragOpen / 140, 0, 1.08);
      return;
    }
    if (open) return;
    final value = slot.dy.value + towardsEdge;
    final free = value > 0 && _options.swipes.contains(ChimeSwipe.edge);
    slot.dy.value = free ? value : slot.dy.value + towardsEdge * .2;
  }

  void _endY(_Slot slot, double velocity) {
    final towardsEdge = _top ? -velocity : velocity;
    if (_dragOpen != 0) {
      final moved = _dragOpen;
      _dragOpen = 0;
      final open = towardsEdge.abs() > 300 ? towardsEdge < 0 : (_controller.isExpanded ? moved > -40 : moved > 40);
      open ? _controller.expand() : _controller.collapse();
      _openTo(_controller.isExpanded ? 1 : 0, velocity: -towardsEdge / 140, force: true);
      return;
    }
    if (slot.leaving || slot.dy.value == 0) return;
    final flung = towardsEdge > _options.swipeVelocity;
    final far = slot.dy.value > slot.size.height * _options.swipeThreshold;
    if (slot.dy.value > 0 && _options.swipes.contains(ChimeSwipe.edge) && (flung || far)) {
      _controller._remove(slot.entry.id, ChimeDismissReason.swipe);
    } else {
      _settle(slot.dy, towardsEdge);
    }
  }

  // Building.

  ChimeStyle _baseStyle(BuildContext context) {
    final material = context.findAncestorWidgetOfExactType<Theme>() != null;
    final theme = Theme.of(context);
    final brightness = _options.brightness ??
        (material
            ? theme.brightness
            : CupertinoTheme.maybeBrightnessOf(context) ?? MediaQuery.platformBrightnessOf(context));
    return (brightness == Brightness.dark ? ChimeStyle.dark : ChimeStyle.light)
        .merge(theme.extension<ChimeStyle>())
        .merge(_options.style);
  }

  TextStyle _baseText(BuildContext context) {
    final TextStyle style;
    if (context.findAncestorWidgetOfExactType<Theme>() != null) {
      style = Theme.of(context).textTheme.bodyMedium!;
    } else if (context.findAncestorWidgetOfExactType<CupertinoTheme>() != null) {
      style = CupertinoTheme.of(context).textTheme.textStyle;
    } else {
      style = const TextStyle();
    }
    return style.copyWith(decoration: TextDecoration.none);
  }

  Widget _card(BuildContext context, _Slot slot, int index, int count, ChimeStyle base) {
    final options = _options;
    final chime = slot.entry.chime;
    final open = _controller.isExpanded;
    final details = ChimeDetails._(
      id: slot.entry.id,
      chime: chime,
      controller: _controller,
      style: base.merge(chime.style),
      index: index,
      count: count,
      isExpanded: open,
    );
    final builder = chime.builder ?? options.builder;
    final assisted = MediaQuery.accessibleNavigationOf(context);
    final showClose = switch (options.closeButton) {
      ChimeCloseButton.always => true,
      ChimeCloseButton.never => false,
      ChimeCloseButton.auto => (open && count > 1) ||
          assisted ||
          _scope.hasFocus ||
          (_controller._timeFor(chime) == null && chime.kind != ChimeKind.loading),
    };
    final canOpen = count > 1 && !open;
    final live = kIsWeb || defaultTargetPlatform == TargetPlatform.android;
    final sideways = options.swipes.contains(ChimeSwipe.start) || options.swipes.contains(ChimeSwipe.end);
    return _SlotWidget(
      key: ObjectKey(slot),
      slot: slot,
      child: RepaintBoundary(
        child: ExcludeSemantics(
          excluding: slot.leaving,
          child: Semantics(
            container: true,
            liveRegion: live,
            label: chime.semanticLabel,
            onTap: chime.onTap,
            onDismiss: slot.leaving ? null : details.dismiss,
            customSemanticsActions: {
              CustomSemanticsAction(label: options.labels.dismiss): details.dismiss,
              if (canOpen) CustomSemanticsAction(label: options.labels.expand): _controller.expand,
              if (count > 1 && open) CustomSemanticsAction(label: options.labels.collapse): _controller.collapse,
            },
            child: Focus(
              focusNode: slot.focus,
              canRequestFocus: !slot.leaving,
              descendantsAreFocusable: !slot.leaving,
              onKeyEvent: (_, event) => _onCardKey(slot, event),
              child: MouseRegion(
                onEnter: (_) => _onHover(true),
                onExit: (_) => _onHover(false),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: () => _onTap(slot),
                  onHorizontalDragUpdate: sideways ? (details) => _dragX(_dragged(slot), details) : null,
                  onHorizontalDragEnd:
                      sideways ? (details) => _endX(_dragged(slot), details.primaryVelocity ?? 0) : null,
                  onHorizontalDragCancel: sideways ? () => _endX(_dragged(slot), 0) : null,
                  onVerticalDragUpdate: (details) => _dragY(_dragged(slot), details),
                  onVerticalDragEnd: (details) => _endY(_dragged(slot), details.primaryVelocity ?? 0),
                  onVerticalDragCancel: () => _endY(_dragged(slot), 0),
                  child: IgnorePointer(
                    ignoring: index > 0 && !open,
                    child: _FocusRing(
                      node: slot.focus,
                      color: details.style.focusColor!,
                      shape: details.style.shape!,
                      child: ExcludeSemantics(
                        excluding: chime.semanticLabel != null && chime.action == null && !showClose,
                        child: builder != null
                            ? Builder(builder: (context) => builder(context, details))
                            : _DefaultCard(
                                details: details,
                                showClose: showClose,
                                labels: options.labels,
                                fade: _reduce ? Duration.zero : const Duration(milliseconds: 180),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _overlay(BuildContext context) {
    final options = _options;
    final media = MediaQuery.of(context);
    final direction = Directionality.of(context);
    var safe = options.useSafeArea ? media.viewPadding : EdgeInsets.zero;
    if (options.avoidKeyboard) safe = safe.copyWith(bottom: math.max(safe.bottom, media.viewInsets.bottom));
    final alignment = options.alignment.resolve(direction);
    _top = alignment.y < 0;
    final base = _baseStyle(context);
    final count = _here.length;
    var index = 0;
    return DefaultTextStyle(
      style: _baseText(context),
      child: FocusScope(
        node: _scope,
        child: _StackLayout(
          key: _layoutKey,
          stage: _stage,
          insets: safe + options.margin.resolve(direction),
          alignment: alignment,
          options: options,
          reduceMotion: _reduce,
          children: [
            for (final slot in _slots) _card(context, slot, slot.leaving ? index : index++, count, base),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _Scope(
        controller: _controller,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            if (_slots.isNotEmpty) Positioned.fill(child: DisplayFeatureSubScreen(child: Builder(builder: _overlay))),
          ],
        ),
      );
}

/// Outlines the card while the keyboard is on it.
class _FocusRing extends StatelessWidget {
  const _FocusRing({required this.node, required this.color, required this.shape, required this.child});

  final FocusNode node;
  final Color color;
  final ShapeBorder shape;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: node,
        builder: (context, child) => CustomPaint(
          foregroundPainter: node.hasPrimaryFocus ? _RingPainter(color, shape, Directionality.of(context)) : null,
          child: child,
        ),
        child: child,
      );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.color, this.shape, this.direction);

  final Color color;
  final ShapeBorder shape;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
        shape.getOuterPath((Offset.zero & size).inflate(2), textDirection: direction),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.shape != shape || old.direction != direction;
}

part of '../stack_chime.dart';

/// One card's moving values. It outlives its entry until the card has left the screen.
class _Slot {
  _Slot(this.entry, TickerProvider vsync)
      : presence = AnimationController(vsync: vsync, animationBehavior: AnimationBehavior.preserve, upperBound: 2),
        dx = AnimationController.unbounded(vsync: vsync, animationBehavior: AnimationBehavior.preserve),
        dy = AnimationController.unbounded(vsync: vsync, animationBehavior: AnimationBehavior.preserve),
        resize = AnimationController(vsync: vsync, value: 1);

  final _Entry entry;
  final focus = FocusNode(debugLabel: 'StackChime toast');

  /// 0 is off screen, 1 is in place.
  final AnimationController presence;

  /// How far a finger has moved the card, and towards the edge for [dy].
  final AnimationController dx, dy;

  /// Runs from the old height to the new one when an update changes the card.
  final AnimationController resize;

  bool leaving = false;

  /// Set by the layout.
  Size size = Size.zero;

  Listenable get motion => Listenable.merge([presence, dx, dy, resize]);

  /// How much of a place the card still takes. The cards behind move up as this falls.
  double get weight {
    if (size.isEmpty) return clampDouble(presence.value, 0, 1);
    final away = math.max(dx.value.abs() / size.width, dy.value.abs() / size.height);
    return clampDouble(presence.value, 0, 1) * (1 - clampDouble(away, 0, 1));
  }

  void dispose() {
    focus.dispose();
    presence.dispose();
    dx.dispose();
    dy.dispose();
    resize.dispose();
  }
}

/// Everything the layout reads on each frame.
class _Stage extends ChangeNotifier {
  _Stage(TickerProvider vsync)
      : expansion = AnimationController.unbounded(vsync: vsync, animationBehavior: AnimationBehavior.preserve) {
    expansion.addListener(tick);
  }

  final AnimationController expansion;

  /// How far a list taller than the screen has been moved. Null until someone moves it.
  double? scroll;

  /// Set by the layout.
  double maxScroll = 0;

  void tick() => notifyListeners();

  @override
  void dispose() {
    expansion.dispose();
    super.dispose();
  }
}

class _SlotData extends ContainerBoxParentData<RenderBox> {
  _Slot? slot;
  double fromHeight = 0;
  double? toHeight;
  double? width;
  bool resizing = false;
  double opacity = 1;
  final transform = Matrix4.identity();
}

class _SlotWidget extends ParentDataWidget<_SlotData> {
  const _SlotWidget({super.key, required this.slot, required super.child});

  final _Slot slot;

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as _SlotData;
    if (data.slot == slot) return;
    data.slot = slot;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _StackLayout;
}

/// Lays the cards out from the front to the back.
class _StackLayout extends MultiChildRenderObjectWidget {
  const _StackLayout({
    super.key,
    required this.stage,
    required this.insets,
    required this.alignment,
    required this.options,
    required this.reduceMotion,
    required super.children,
  });

  final _Stage stage;
  final EdgeInsets insets;
  final Alignment alignment;
  final StackChimeOptions options;
  final bool reduceMotion;

  @override
  _RenderStack createRenderObject(BuildContext context) =>
      _RenderStack(stage, insets, alignment, options, reduceMotion);

  @override
  void updateRenderObject(BuildContext context, _RenderStack renderObject) =>
      renderObject.configure(stage, insets, alignment, options, reduceMotion);
}

class _RenderStack extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _SlotData>, RenderBoxContainerDefaultsMixin<RenderBox, _SlotData> {
  _RenderStack(this._stage, this._insets, this._alignment, this._options, this._reduceMotion);

  _Stage _stage;
  EdgeInsets _insets;
  Alignment _alignment;
  StackChimeOptions _options;
  bool _reduceMotion;

  bool get _top => _alignment.y < 0;

  void configure(_Stage stage, EdgeInsets insets, Alignment alignment, StackChimeOptions options, bool reduceMotion) {
    if (stage != _stage) {
      if (attached) {
        _stage.removeListener(markNeedsLayout);
        stage.addListener(markNeedsLayout);
      }
      _stage = stage;
    }
    if (insets == _insets && alignment == _alignment && options == _options && reduceMotion == _reduceMotion) return;
    _insets = insets;
    _alignment = alignment;
    _options = options;
    _reduceMotion = reduceMotion;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SlotData) child.parentData = _SlotData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _stage.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _stage.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  bool get isRepaintBoundary => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  /// The card's height, on its way from the old one to the new one after an update.
  double _heightOf(RenderBox child, _SlotData data) {
    final natural = child.size.height;
    if (data.toHeight == null || data.width != child.size.width || _reduceMotion) {
      data
        ..fromHeight = natural
        ..toHeight = natural
        ..resizing = false;
    } else if ((natural - data.toHeight!).abs() > .5) {
      data
        ..fromHeight = _shown(data)
        ..toHeight = natural
        ..resizing = true;
      final slot = data.slot!;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        data.resizing = false;
        if (attached && child.parent == this) unawaited(slot.resize.forward(from: 0));
      });
    }
    data.width = child.size.width;
    return _shown(data);
  }

  double _shown(_SlotData data) => data.resizing
      ? data.fromHeight
      : lerpDouble(data.fromHeight, data.toHeight, Curves.easeInOutCubic.transform(data.slot!.resize.value))!;

  @override
  void performLayout() {
    final area = _insets.deflateRect(Offset.zero & size);
    final width = clampDouble(area.width, 0, _options.maxWidth);
    final loose = BoxConstraints(minWidth: _options.shrinkWrap ? 0 : width, maxWidth: width);
    final heights = <double>[];
    var front = 0.0;
    var uncovered = 1.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final data = child.parentData! as _SlotData;
      child.layout(loose, parentUsesSize: true);
      final height = _heightOf(child, data);
      data.slot!.size = Size(child.size.width, height);
      heights.add(height);
      final weight = data.slot!.weight;
      front += height * weight * uncovered;
      uncovered *= 1 - weight;
    }
    if (heights.isEmpty) return;
    front = uncovered < 1 ? front / (1 - uncovered) : heights.first;

    final open = _stage.expansion.value;
    final openClamped = clampDouble(open, 0, 1);
    var depth = 0.0;
    var listed = 0.0;
    final near = <double>[];
    var index = 0;
    for (var child = firstChild; child != null; child = childAfter(child), index++) {
      final data = child.parentData! as _SlotData;
      final slot = data.slot!;
      final weight = slot.weight;
      final presence = slot.presence.value;
      final covered = math.min(depth, 1.0);
      final behind = covered * (1 - openClamped);
      final height = lerpDouble(heights[index], front, behind)!;
      if ((height - child.size.height).abs() > .01) {
        child.layout(loose.tighten(height: height), parentUsesSize: true);
      }
      // In the stack a card's far edge shows behind the front one. In the list the cards sit one after another.
      final stacked = front + _options.peek * depth * math.min(presence, 1) - height;
      var position = lerpDouble(stacked, listed, open)!;
      final slides = _reduceMotion ? 0.0 : (1 - covered) * (1 - openClamped);
      final edge = _top ? _insets.top : _insets.bottom;
      position -= (1 - presence) * slides * (height + edge + 24) + slot.dy.value;
      near.add(position);
      data.opacity = clampDouble(lerpDouble(presence, 1, slides)!, 0, 1);
      listed += weight * (heights[index] + _options.gap);
      depth += weight;
    }

    final extent = lerpDouble(
      front + _options.peek * math.max(0, depth - 1),
      math.max(0, listed - _options.gap),
      openClamped,
    )!;
    final overflow = math.max(0.0, extent - area.height);
    _stage.maxScroll = overflow;
    // A single tall card at the bottom starts from its first line.
    final scroll = clampDouble(_stage.scroll ?? (!_top && open < .5 ? overflow : 0), 0, overflow);

    index = 0;
    depth = 0;
    for (var child = firstChild; child != null; child = childAfter(child), index++) {
      final data = child.parentData! as _SlotData;
      final at = near[index] - scroll;
      final x = area.left + (area.width - child.size.width) * (_alignment.x + 1) / 2 + data.slot!.dx.value;
      final y = _top ? area.top + at : area.bottom - at - child.size.height;
      final scale = math.max(.5, 1 - _options.scaleStep * depth * (1 - openClamped));
      final pivotX = child.size.width / 2;
      final pivotY = _top ? child.size.height : 0.0;
      data.offset = Offset(x, y);
      data.transform
        ..setIdentity()
        ..setEntry(0, 0, scale)
        ..setEntry(1, 1, scale)
        ..setEntry(0, 3, x + pivotX * (1 - scale))
        ..setEntry(1, 3, y + pivotY * (1 - scale));
      depth += data.slot!.weight;
    }
    markNeedsSemanticsUpdate();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (var child = lastChild; child != null; child = childBefore(child)) {
      final data = child.parentData! as _SlotData;
      if (data.opacity == 0) continue;
      final current = child;
      void card(PaintingContext context, Offset offset) => context.pushTransform(
            needsCompositing,
            offset,
            data.transform,
            (context, offset) => context.paintChild(current, offset),
          );
      if (data.opacity == 1) {
        card(context, offset);
      } else {
        context.pushOpacity(offset, (data.opacity * 255).round(), card);
      }
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply((child.parentData! as _SlotData).transform);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final data = child.parentData! as _SlotData;
      if (data.slot!.leaving) continue;
      final current = child;
      if (result.addWithPaintTransform(
        transform: data.transform,
        position: position,
        hitTest: (result, position) => current.hitTest(result, position: position),
      )) {
        return true;
      }
    }
    return false;
  }

  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) {
    if (descendant == null || _stage.maxScroll == 0) return;
    final area = _insets.deflateRect(Offset.zero & size);
    final target = MatrixUtils.transformRect(descendant.getTransformTo(this), rect ?? descendant.paintBounds);
    final up = math.min(0.0, target.top - area.top);
    final move = up < 0 ? up : math.max(0.0, target.bottom - area.bottom);
    if (move == 0) return;
    final from = _stage.scroll ?? (_top ? 0 : _stage.maxScroll * (_stage.expansion.value < .5 ? 1 : 0));
    _stage.scroll = clampDouble(from + (_top ? move : -move), 0, _stage.maxScroll);
    // This can be called while the tree is being laid out.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) _stage.tick();
    });
    SchedulerBinding.instance.scheduleFrame();
  }
}

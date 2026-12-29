part of '../stack_chime.dart';

const _minTarget = 48.0;

/// The default card.
class _DefaultCard extends StatelessWidget {
  const _DefaultCard({required this.details, required this.showClose, required this.labels, required this.fade});

  final ChimeDetails details;
  final bool showClose;
  final ChimeLabels labels;
  final Duration fade;

  @override
  Widget build(BuildContext context) {
    final chime = details.chime;
    final style = details.style;
    final padding = style.padding!.resolve(Directionality.of(context));
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final startPad = rtl ? padding.right : padding.left;
    final endPad = rtl ? padding.left : padding.right;
    final action = chime.action;
    final hasButtons = action != null || showClose;
    // Large text needs the whole width, so the buttons go below it. A narrow screen gets there sooner.
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final below = hasButtons && (scale > 1.375 || MediaQuery.sizeOf(context).width / scale < 280);
    final spacing = style.spacing!;
    final icon = chime.icon ?? style.icons?[chime.kind];

    final buttons = [
      if (action != null)
        _ChimeButton(
          onPressed: () {
            if (action.dismisses) {
              details.controller._remove(details.id, ChimeDismissReason.action);
            }
            action.onPressed();
          },
          focusColor: style.focusColor!,
          child: Text(action.label, style: style.actionStyle),
        ),
      if (showClose)
        _ChimeButton(
          onPressed: details.dismiss,
          focusColor: style.focusColor!,
          semanticLabel: labels.dismiss,
          child: style.closeIcon == null
              ? _Glyph.close(color: style.closeColor!, size: style.closeSize!)
              : IconTheme(
                  data: IconThemeData(color: style.closeColor, size: style.closeSize),
                  child: style.closeIcon!,
                ),
        ),
    ];

    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (chime.title != null) Text(chime.title!, style: style.titleStyle),
        if (chime.title != null && chime.message != null) SizedBox(height: style.textSpacing),
        if (chime.message != null)
          Text(chime.message!, style: chime.title == null ? style.titleStyle : style.messageStyle),
      ],
    );

    final body = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: startPad),
        if (chime.showIcon) ...[
          Padding(
            padding: EdgeInsets.only(top: padding.top, bottom: padding.bottom),
            child: AnimatedSwitcher(
              duration: fade,
              child: KeyedSubtree(
                key: ValueKey(icon ?? chime.kind),
                child: icon == null
                    ? _Glyph(kind: chime.kind, color: style.colorOf(chime.kind)!, size: style.iconSize!)
                    : IconTheme(
                        data: IconThemeData(color: style.colorOf(chime.kind), size: style.iconSize),
                        child: icon,
                      ),
              ),
            ),
          ),
          SizedBox(width: spacing),
        ],
        Flexible(
          fit: details.controller._options.shrinkWrap ? FlexFit.loose : FlexFit.tight,
          child: Padding(
            padding: EdgeInsets.only(top: padding.top, bottom: below ? 0 : padding.bottom),
            child: AnimatedSwitcher(
              duration: fade,
              layoutBuilder: (current, previous) => Stack(
                children: [
                  // The old words fade over the new ones without holding the card at their height.
                  for (final old in previous)
                    Positioned(top: 0, left: 0, right: 0, child: ExcludeSemantics(child: old)),
                  if (current != null) current,
                ],
              ),
              child: KeyedSubtree(key: ValueKey((chime.title, chime.message)), child: text),
            ),
          ),
        ),
        if (hasButtons && !below) ...buttons,
        SizedBox(width: hasButtons && !below ? math.max(0, endPad - 12) : endPad),
      ],
    );

    return _Surface(
      style: style,
      child: ClipRect(
        child: OverflowBox(
          // The edge that shows behind the front card is padding, not a slice of text.
          alignment: details.controller._options.alignment.y < 0 ? Alignment.bottomCenter : Alignment.topCenter,
          fit: OverflowBoxFit.deferToChild,
          minHeight: 0,
          maxHeight: double.infinity,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: style.minHeight!),
            child: below
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      body,
                      Padding(
                        padding: EdgeInsetsDirectional.only(end: math.max(0, endPad - 12)),
                        child: Wrap(alignment: WrapAlignment.end, children: buttons),
                      ),
                    ],
                  )
                : Align(widthFactor: 1, heightFactor: 1, child: body),
          ),
        ),
      ),
    );
  }
}

/// The card's shadow, blur, fill and border.
class _Surface extends StatelessWidget {
  const _Surface({required this.style, required this.child});

  final ChimeStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    Widget fill = DecoratedBox(
      decoration: ShapeDecoration(
        color: style.gradient == null ? style.background : null,
        gradient: style.gradient,
        shape: style.shape!,
      ),
      child: child,
    );
    if (style.blur! > 0) {
      fill = ClipPath(
        clipper: ShapeBorderClipper(shape: style.shape!, textDirection: direction),
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: style.blur!, sigmaY: style.blur!), child: fill),
      );
    }
    return CustomPaint(painter: _ShadowPainter(style.shape!, style.shadows!, direction), child: fill);
  }
}

/// Paints only outside the card, so a see-through card isn't darkened by its own shadow.
class _ShadowPainter extends CustomPainter {
  const _ShadowPainter(this.shape, this.shadows, this.direction);

  final ShapeBorder shape;
  final List<BoxShadow> shadows;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty) return;
    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(200))
          ..addPath(shape.getOuterPath(rect, textDirection: direction), Offset.zero),
      );
    for (final shadow in shadows) {
      final path = shape.getOuterPath(
        rect.shift(shadow.offset).inflate(shadow.spreadRadius),
        textDirection: direction,
      );
      canvas.drawPath(path, shadow.toPaint());
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) =>
      old.shape != shape || old.direction != direction || !listEquals(old.shadows, shadows);
}

class _ChimeButton extends StatefulWidget {
  const _ChimeButton({required this.onPressed, required this.focusColor, required this.child, this.semanticLabel});

  final VoidCallback onPressed;
  final Color focusColor;
  final Widget child;
  final String? semanticLabel;

  @override
  State<_ChimeButton> createState() => _ChimeButtonState();
}

class _ChimeButtonState extends State<_ChimeButton> {
  bool _down = false;
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.semanticLabel,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          onShowFocusHighlight: (on) => setState(() => _focus = on),
          onShowHoverHighlight: (on) => setState(() => _hover = on),
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed())},
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _down = true),
            onTapCancel: () => setState(() => _down = false),
            onTap: () {
              setState(() => _down = false);
              widget.onPressed();
            },
            child: Opacity(
              opacity: _down ? .6 : (_hover ? .8 : 1),
              child: Container(
                constraints: const BoxConstraints(minWidth: _minTarget, minHeight: _minTarget),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundDecoration: _focus
                    ? BoxDecoration(
                        border: Border.all(color: widget.focusColor, width: 2),
                        borderRadius: const BorderRadius.all(Radius.circular(8)),
                      )
                    : null,
                child: Align(widthFactor: 1, heightFactor: 1, child: widget.child),
              ),
            ),
          ),
        ),
      );
}

/// The icons are drawn here, so they need no icon font.
class _Glyph extends StatefulWidget {
  const _Glyph({required ChimeKind this.kind, required this.color, required this.size});

  const _Glyph.close({required this.color, required this.size}) : kind = null;

  final ChimeKind? kind;
  final Color color;
  final double size;

  @override
  State<_Glyph> createState() => _GlyphState();
}

class _GlyphState extends State<_Glyph> with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this, value: 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _motion.value = 1;
    } else if (widget.kind == ChimeKind.loading) {
      if (!_motion.isAnimating) unawaited(_motion.repeat(period: const Duration(milliseconds: 900)));
    } else if (widget.kind == ChimeKind.success && !_motion.isAnimating) {
      _motion.duration = const Duration(milliseconds: 380);
      unawaited(_motion.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(size: Size.square(widget.size), painter: _GlyphPainter(widget.kind, widget.color, _motion)),
      );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.kind, this.color, this.motion) : super(repaint: motion);

  final ChimeKind? kind;
  final Color color;
  final Animation<double> motion;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()..color = color;
    const middle = Offset(12, 12);
    switch (kind) {
      case null:
        canvas
          ..drawLine(const Offset(6, 6), const Offset(18, 18), line)
          ..drawLine(const Offset(18, 6), const Offset(6, 18), line);
      case ChimeKind.info:
        canvas
          ..drawCircle(middle, 9, line)
          ..drawLine(const Offset(12, 11), const Offset(12, 16.5), line)
          ..drawCircle(const Offset(12, 7.7), 1.2, dot);
      case ChimeKind.error:
        canvas
          ..drawCircle(middle, 9, line)
          ..drawLine(const Offset(12, 7.5), const Offset(12, 13), line)
          ..drawCircle(const Offset(12, 16.3), 1.2, dot);
      case ChimeKind.warning:
        canvas
          ..drawPath(
            Path()
              ..moveTo(12, 3.5)
              ..lineTo(21.5, 20)
              ..lineTo(2.5, 20)
              ..close(),
            line,
          )
          ..drawLine(const Offset(12, 9.5), const Offset(12, 14), line)
          ..drawCircle(const Offset(12, 17), 1.1, dot);
      case ChimeKind.success:
        canvas.drawCircle(middle, 9, line);
        final tick = Path()
          ..moveTo(7.8, 12.4)
          ..lineTo(10.8, 15.3)
          ..lineTo(16.3, 9.2);
        for (final PathMetric part in tick.computeMetrics()) {
          final drawn = Curves.easeOut.transform(clampDouble(motion.value, 0, 1));
          if (drawn > 0) canvas.drawPath(part.extractPath(0, part.length * drawn), line);
        }
      case ChimeKind.loading:
        canvas
          ..drawCircle(middle, 9, Paint.from(line)..color = color.withAlpha(64))
          ..drawArc(Rect.fromCircle(center: middle, radius: 9), motion.value * 2 * math.pi, 1.6, false, line);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.kind != kind || old.color != color;
}

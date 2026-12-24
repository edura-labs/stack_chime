part of '../stack_chime.dart';

/// What happens when the stack is full.
enum ChimeOverflow {
  /// New toasts wait for a place.
  queue,

  /// The oldest toast on screen makes way.
  dropOldest,
}

/// Which toast is in front.
enum ChimeOrder {
  /// New toasts push older ones back.
  newestInFront,

  /// New toasts join behind the older ones.
  oldestInFront,
}

/// A direction a toast can be swiped away in.
enum ChimeSwipe {
  /// Towards the start of a line: left in English, right in Arabic.
  start,

  /// Towards the end of a line.
  end,

  /// Towards the screen edge the stack sits on.
  edge,
}

/// When the close button shows.
enum ChimeCloseButton {
  /// On open stacks, on toasts that never time out, and while a screen reader or a keyboard is in use.
  auto,

  /// Always.
  always,

  /// Never. Swiping, Escape and the screen reader's Dismiss action still work.
  never,
}

/// How the stack moves. Reduced motion replaces all of it with a short fade.
@immutable
class ChimeMotion {
  /// Creates motion settings.
  const ChimeMotion({
    this.spring = defaultSpring,
    this.enterDuration = const Duration(milliseconds: 360),
    this.exitDuration = const Duration(milliseconds: 200),
    this.moveDuration = const Duration(milliseconds: 300),
    this.enterCurve = Curves.easeOutCubic,
    this.exitCurve = Curves.easeIn,
    this.moveCurve = Curves.easeInOutCubic,
  });

  /// A quick spring that settles without a visible bounce.
  static const SpringDescription defaultSpring = SpringDescription(mass: 1, stiffness: 420, damping: 36);

  /// Drives entering, opening, closing and letting go of a drag. Set it to null to use the durations and curves.
  final SpringDescription? spring;

  /// How long entering takes without a [spring].
  final Duration enterDuration;

  /// How long leaving takes. Leaving never uses the spring.
  final Duration exitDuration;

  /// How long opening, closing and settling take without a [spring].
  final Duration moveDuration;

  /// The entering curve without a [spring].
  final Curve enterCurve;

  /// The leaving curve.
  final Curve exitCurve;

  /// The opening, closing and settling curve without a [spring].
  final Curve moveCurve;
}

/// The words screen readers hear. Translate them for your app.
@immutable
class ChimeLabels {
  /// Creates labels.
  const ChimeLabels({this.dismiss = 'Dismiss', this.expand = 'Show all', this.collapse = 'Show less'});

  /// Closes one toast.
  final String dismiss;

  /// Opens the stack.
  final String expand;

  /// Closes the stack back up.
  final String collapse;
}

/// How a [StackChime] behaves and where it sits.
@immutable
class StackChimeOptions {
  /// Creates options.
  const StackChimeOptions({
    this.alignment = AlignmentDirectional.bottomCenter,
    this.margin = const EdgeInsetsDirectional.all(16),
    this.maxWidth = 440,
    this.shrinkWrap = false,
    this.useSafeArea = true,
    this.avoidKeyboard = true,
    this.maxVisible = 3,
    this.maxQueued = 20,
    this.overflow = ChimeOverflow.queue,
    this.order = ChimeOrder.newestInFront,
    this.duration = const Duration(seconds: 5),
    this.actionDuration = const Duration(seconds: 10),
    this.peek = 10,
    this.scaleStep = .05,
    this.gap = 8,
    this.swipes = const {ChimeSwipe.start, ChimeSwipe.end, ChimeSwipe.edge},
    this.swipeThreshold = .35,
    this.swipeVelocity = 700,
    this.expandOnTap = true,
    this.expandOnDrag = true,
    this.expandOnHover = true,
    this.collapseOnTapOutside = true,
    this.closeButton = ChimeCloseButton.auto,
    this.haptic = ChimeHaptic.none,
    this.motion = const ChimeMotion(),
    this.labels = const ChimeLabels(),
    this.brightness,
    this.style,
    this.builder,
    this.onShown,
    this.onDismissed,
  })  : assert(maxVisible > 0, 'Show at least one toast.'),
        assert(maxQueued >= 0, 'maxQueued cannot be negative.'),
        assert(swipeThreshold > 0 && swipeThreshold <= 1, 'swipeThreshold is a share of the card, from 0 to 1.');

  /// Where the stack sits. A negative y puts it at the top, anything else at the bottom.
  final AlignmentDirectional alignment;

  /// Space kept around the stack, inside the safe area.
  final EdgeInsetsGeometry margin;

  /// The widest a toast can be.
  final double maxWidth;

  /// Whether a toast is only as wide as its content.
  final bool shrinkWrap;

  /// Whether to keep clear of notches, rounded corners and system bars.
  final bool useSafeArea;

  /// Whether to move above the on-screen keyboard.
  final bool avoidKeyboard;

  /// The most toasts on screen at once.
  final int maxVisible;

  /// The most toasts waiting. When full, the one that has waited longest is dropped.
  final int maxQueued;

  /// What happens when [maxVisible] is reached.
  final ChimeOverflow overflow;

  /// Which toast is in front.
  final ChimeOrder order;

  /// How long a toast stays.
  final Duration duration;

  /// How long a toast with an action stays.
  final Duration actionDuration;

  /// How far each toast shows behind the one in front.
  final double peek;

  /// How much smaller each toast is than the one in front.
  final double scaleStep;

  /// The space between toasts when the stack is open.
  final double gap;

  /// The directions a toast can be swiped away in.
  final Set<ChimeSwipe> swipes;

  /// The share of the card a slow swipe must cover.
  final double swipeThreshold;

  /// The speed, in logical pixels a second, that dismisses at any distance.
  final double swipeVelocity;

  /// Whether a tap opens and closes the stack.
  final bool expandOnTap;

  /// Whether dragging away from the edge opens the stack.
  final bool expandOnDrag;

  /// Whether a mouse over the stack opens it.
  final bool expandOnHover;

  /// Whether a tap elsewhere closes the open stack. That tap still reaches what is under it.
  final bool collapseOnTapOutside;

  /// When the close button shows.
  final ChimeCloseButton closeButton;

  /// The vibration played as each toast appears.
  final ChimeHaptic haptic;

  /// How the stack moves.
  final ChimeMotion motion;

  /// The words screen readers hear.
  final ChimeLabels labels;

  /// Whether the default style is the light or the dark one. When null, it follows the app's theme, then the device.
  ///
  /// Set it when the app's theme comes from another package, such as `material_ui`, which can't be read from here.
  final Brightness? brightness;

  /// Overrides parts of the theme's style.
  final ChimeStyle? style;

  /// Builds every card that has no builder of its own.
  final ChimeBuilder? builder;

  /// Runs when a toast reaches the screen.
  final void Function(String id, Chime chime)? onShown;

  /// Runs once when any toast goes away.
  final void Function(String id, Chime chime, ChimeDismissReason reason)? onDismissed;
}

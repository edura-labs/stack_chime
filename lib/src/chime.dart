part of '../stack_chime.dart';

/// What a toast is about. It picks the icon and its colour, and [loading] never times out.
enum ChimeKind {
  /// Plain information.
  info,

  /// Something finished well.
  success,

  /// Something to look at soon.
  warning,

  /// Something failed.
  error,

  /// Work in progress. It stays until it is updated or dismissed.
  loading,
}

/// Why a toast went away.
enum ChimeDismissReason {
  /// Its time ran out.
  timeout,

  /// The person swiped it away.
  swipe,

  /// The person used its action.
  action,

  /// The person used the close button, the Escape key or a screen reader's Dismiss action.
  close,

  /// Your code called [StackChimeController.dismiss] or [StackChimeController.dismissAll].
  code,

  /// The stack or the queue was full. See [ChimeOverflow].
  overflow,
}

/// The vibration played as a toast appears.
enum ChimeHaptic {
  /// No vibration.
  none,

  /// The light tick of a changed selection.
  selection,

  /// A light tap.
  light,

  /// A medium tap.
  medium,

  /// A heavy tap.
  heavy;

  void _play() => switch (this) {
        none => null,
        selection => HapticFeedback.selectionClick(),
        light => HapticFeedback.lightImpact(),
        medium => HapticFeedback.mediumImpact(),
        heavy => HapticFeedback.heavyImpact(),
      };
}

/// A button on a toast, such as Undo.
@immutable
class ChimeAction {
  /// Creates an action. [onPressed] runs at most once when [dismisses] is true.
  const ChimeAction({required this.label, required this.onPressed, this.dismisses = true});

  /// The button's text.
  final String label;

  /// Runs when the button is pressed.
  final VoidCallback onPressed;

  /// Whether the toast goes away when the button is pressed.
  final bool dismisses;
}

/// Builds a toast's card. Return the whole card, with its own background.
typedef ChimeBuilder = Widget Function(BuildContext context, ChimeDetails details);

/// What a [ChimeBuilder] can read and do.
@immutable
class ChimeDetails {
  const ChimeDetails._({
    required this.id,
    required this.chime,
    required this.controller,
    required this.style,
    required this.index,
    required this.count,
    required this.isExpanded,
  });

  /// The toast's id.
  final String id;

  /// The toast itself.
  final Chime chime;

  /// The controller that shows it.
  final StackChimeController controller;

  /// The style after the defaults, the theme, the options and the toast's own style are merged.
  final ChimeStyle style;

  /// Its place in the stack. The front toast is 0.
  final int index;

  /// How many toasts are on screen.
  final int count;

  /// Whether the stack is open as a list.
  final bool isExpanded;

  /// Closes this toast.
  void dismiss() => controller._remove(id, ChimeDismissReason.close);
}

/// One toast.
@immutable
class Chime {
  /// Creates a toast.
  ///
  /// Give it an [id] to update it later, or to merge repeats: showing the same id again changes the toast in place.
  const Chime({
    this.id,
    this.title,
    this.message,
    this.kind = ChimeKind.info,
    this.icon,
    this.showIcon = true,
    this.action,
    this.duration,
    this.persistent = false,
    this.haptic,
    this.style,
    this.builder,
    this.semanticLabel,
    this.onTap,
    this.onDismissed,
  }) : assert(title != null || message != null || builder != null, 'Give the toast a title, a message or a builder.');

  /// Names the toast. One is made up when this is null.
  final String? id;

  /// The main line.
  final String? title;

  /// A second line, or the only one.
  final String? message;

  /// Picks the icon and its colour.
  final ChimeKind kind;

  /// Takes the place of the [kind]'s icon.
  final Widget? icon;

  /// Whether to show an icon at all.
  final bool showIcon;

  /// A button, such as Undo.
  final ChimeAction? action;

  /// How long it stays. When null, [StackChimeOptions.duration] or [StackChimeOptions.actionDuration] is used.
  final Duration? duration;

  /// Keeps the toast until it is dismissed.
  final bool persistent;

  /// Overrides [StackChimeOptions.haptic].
  final ChimeHaptic? haptic;

  /// Overrides parts of the style for this toast.
  final ChimeStyle? style;

  /// Builds the whole card.
  final ChimeBuilder? builder;

  /// What screen readers say in place of the text on the card.
  final String? semanticLabel;

  /// Runs when the card is tapped. Without it, a tap opens or closes the stack.
  final VoidCallback? onTap;

  /// Runs once when the toast goes away.
  final ValueChanged<ChimeDismissReason>? onDismissed;

  /// A copy with some values changed.
  Chime copyWith({
    String? id,
    String? title,
    String? message,
    ChimeKind? kind,
    Widget? icon,
    bool? showIcon,
    ChimeAction? action,
    Duration? duration,
    bool? persistent,
    ChimeHaptic? haptic,
    ChimeStyle? style,
    ChimeBuilder? builder,
    String? semanticLabel,
    VoidCallback? onTap,
    ValueChanged<ChimeDismissReason>? onDismissed,
  }) =>
      Chime(
        id: id ?? this.id,
        title: title ?? this.title,
        message: message ?? this.message,
        kind: kind ?? this.kind,
        icon: icon ?? this.icon,
        showIcon: showIcon ?? this.showIcon,
        action: action ?? this.action,
        duration: duration ?? this.duration,
        persistent: persistent ?? this.persistent,
        haptic: haptic ?? this.haptic,
        style: style ?? this.style,
        builder: builder ?? this.builder,
        semanticLabel: semanticLabel ?? this.semanticLabel,
        onTap: onTap ?? this.onTap,
        onDismissed: onDismissed ?? this.onDismissed,
      );
}

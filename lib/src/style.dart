part of '../stack_chime.dart';

/// How the default card looks. Every value left null comes from the next style down.
///
/// The order is the toast's own style, then [StackChimeOptions.style], then the one in your `ThemeData.extensions`,
/// then [ChimeStyle.light] or [ChimeStyle.dark].
@immutable
class ChimeStyle extends ThemeExtension<ChimeStyle> {
  /// Creates a style.
  const ChimeStyle({
    this.background,
    this.gradient,
    this.shape,
    this.shadows,
    this.blur,
    this.padding,
    this.spacing,
    this.minHeight,
    this.iconSize,
    this.titleStyle,
    this.messageStyle,
    this.actionStyle,
    this.infoColor,
    this.successColor,
    this.warningColor,
    this.errorColor,
    this.loadingColor,
    this.closeColor,
    this.focusColor,
  });

  /// A style from your Material colours.
  factory ChimeStyle.fromColorScheme(ColorScheme colors) => ChimeStyle(
        background: colors.inverseSurface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
        titleStyle: TextStyle(color: colors.onInverseSurface),
        messageStyle: TextStyle(color: colors.onInverseSurface),
        actionStyle: TextStyle(color: colors.inversePrimary),
        infoColor: colors.inversePrimary,
        successColor: colors.inversePrimary,
        warningColor: colors.inversePrimary,
        errorColor: colors.inversePrimary,
        loadingColor: colors.inversePrimary,
        closeColor: colors.onInverseSurface,
        focusColor: colors.inversePrimary,
      );

  /// The default look on light backgrounds.
  static const ChimeStyle light = ChimeStyle(
    background: Color(0xFFFFFFFF),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      side: BorderSide(color: Color(0xFFE1E4EA)),
    ),
    shadows: [
      BoxShadow(color: Color(0x1F101828), blurRadius: 20, offset: Offset(0, 6)),
      BoxShadow(color: Color(0x14101828), blurRadius: 4, offset: Offset(0, 1)),
    ],
    blur: 0,
    padding: EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 14),
    spacing: 12,
    minHeight: 52,
    iconSize: 22,
    titleStyle: TextStyle(color: Color(0xFF14181F), fontSize: 15, height: 1.3, fontWeight: FontWeight.w600),
    messageStyle: TextStyle(color: Color(0xFF4B5563), fontSize: 14, height: 1.4, fontWeight: FontWeight.w400),
    actionStyle: TextStyle(color: Color(0xFF1D4ED8), fontSize: 15, height: 1.3, fontWeight: FontWeight.w600),
    infoColor: Color(0xFF1D4ED8),
    successColor: Color(0xFF15803D),
    warningColor: Color(0xFFB45309),
    errorColor: Color(0xFFB91C1C),
    loadingColor: Color(0xFF4B5563),
    closeColor: Color(0xFF4B5563),
    focusColor: Color(0xFF1D4ED8),
  );

  /// The default look on dark backgrounds.
  static const ChimeStyle dark = ChimeStyle(
    background: Color(0xFF1F242E),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      side: BorderSide(color: Color(0xFF39404D)),
    ),
    shadows: [BoxShadow(color: Color(0x66000000), blurRadius: 20, offset: Offset(0, 6))],
    blur: 0,
    padding: EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 14),
    spacing: 12,
    minHeight: 52,
    iconSize: 22,
    titleStyle: TextStyle(color: Color(0xFFF4F6FA), fontSize: 15, height: 1.3, fontWeight: FontWeight.w600),
    messageStyle: TextStyle(color: Color(0xFFB9C0CC), fontSize: 14, height: 1.4, fontWeight: FontWeight.w400),
    actionStyle: TextStyle(color: Color(0xFF93C5FD), fontSize: 15, height: 1.3, fontWeight: FontWeight.w600),
    infoColor: Color(0xFF93C5FD),
    successColor: Color(0xFF86EFAC),
    warningColor: Color(0xFFFCD34D),
    errorColor: Color(0xFFFCA5A5),
    loadingColor: Color(0xFFB9C0CC),
    closeColor: Color(0xFFB9C0CC),
    focusColor: Color(0xFF93C5FD),
  );

  /// The card's colour.
  final Color? background;

  /// Painted in place of [background].
  final Gradient? gradient;

  /// The card's outline, with its border.
  final ShapeBorder? shape;

  /// The card's shadows.
  final List<BoxShadow>? shadows;

  /// How much to blur what is behind the card. Blurring costs time on low-end phones, so the default is 0.
  final double? blur;

  /// Space inside the card.
  final EdgeInsetsGeometry? padding;

  /// Space between the icon, the text and the buttons.
  final double? spacing;

  /// The least height of a card.
  final double? minHeight;

  /// The icon's size.
  final double? iconSize;

  /// The title's text style.
  final TextStyle? titleStyle;

  /// The message's text style.
  final TextStyle? messageStyle;

  /// The action's text style.
  final TextStyle? actionStyle;

  /// The icon colour for [ChimeKind.info].
  final Color? infoColor;

  /// The icon colour for [ChimeKind.success].
  final Color? successColor;

  /// The icon colour for [ChimeKind.warning].
  final Color? warningColor;

  /// The icon colour for [ChimeKind.error].
  final Color? errorColor;

  /// The spinner colour for [ChimeKind.loading].
  final Color? loadingColor;

  /// The close button's colour.
  final Color? closeColor;

  /// The outline around the card or button that has keyboard focus.
  final Color? focusColor;

  /// The icon colour for [kind].
  Color? colorOf(ChimeKind kind) => switch (kind) {
        ChimeKind.info => infoColor,
        ChimeKind.success => successColor,
        ChimeKind.warning => warningColor,
        ChimeKind.error => errorColor,
        ChimeKind.loading => loadingColor,
      };

  /// This style with every value set in [other] on top. Text styles are merged.
  ChimeStyle merge(ChimeStyle? other) => other == null
      ? this
      : copyWith(
          background: other.background,
          gradient: other.gradient,
          shape: other.shape,
          shadows: other.shadows,
          blur: other.blur,
          padding: other.padding,
          spacing: other.spacing,
          minHeight: other.minHeight,
          iconSize: other.iconSize,
          titleStyle: titleStyle?.merge(other.titleStyle) ?? other.titleStyle,
          messageStyle: messageStyle?.merge(other.messageStyle) ?? other.messageStyle,
          actionStyle: actionStyle?.merge(other.actionStyle) ?? other.actionStyle,
          infoColor: other.infoColor,
          successColor: other.successColor,
          warningColor: other.warningColor,
          errorColor: other.errorColor,
          loadingColor: other.loadingColor,
          closeColor: other.closeColor,
          focusColor: other.focusColor,
        );

  @override
  ChimeStyle copyWith({
    Color? background,
    Gradient? gradient,
    ShapeBorder? shape,
    List<BoxShadow>? shadows,
    double? blur,
    EdgeInsetsGeometry? padding,
    double? spacing,
    double? minHeight,
    double? iconSize,
    TextStyle? titleStyle,
    TextStyle? messageStyle,
    TextStyle? actionStyle,
    Color? infoColor,
    Color? successColor,
    Color? warningColor,
    Color? errorColor,
    Color? loadingColor,
    Color? closeColor,
    Color? focusColor,
  }) =>
      ChimeStyle(
        background: background ?? this.background,
        gradient: gradient ?? this.gradient,
        shape: shape ?? this.shape,
        shadows: shadows ?? this.shadows,
        blur: blur ?? this.blur,
        padding: padding ?? this.padding,
        spacing: spacing ?? this.spacing,
        minHeight: minHeight ?? this.minHeight,
        iconSize: iconSize ?? this.iconSize,
        titleStyle: titleStyle ?? this.titleStyle,
        messageStyle: messageStyle ?? this.messageStyle,
        actionStyle: actionStyle ?? this.actionStyle,
        infoColor: infoColor ?? this.infoColor,
        successColor: successColor ?? this.successColor,
        warningColor: warningColor ?? this.warningColor,
        errorColor: errorColor ?? this.errorColor,
        loadingColor: loadingColor ?? this.loadingColor,
        closeColor: closeColor ?? this.closeColor,
        focusColor: focusColor ?? this.focusColor,
      );

  @override
  ChimeStyle lerp(covariant ChimeStyle? other, double t) => other == null
      ? this
      : ChimeStyle(
          background: Color.lerp(background, other.background, t),
          gradient: Gradient.lerp(gradient, other.gradient, t),
          shape: ShapeBorder.lerp(shape, other.shape, t),
          shadows: BoxShadow.lerpList(shadows, other.shadows, t),
          blur: lerpDouble(blur, other.blur, t),
          padding: EdgeInsetsGeometry.lerp(padding, other.padding, t),
          spacing: lerpDouble(spacing, other.spacing, t),
          minHeight: lerpDouble(minHeight, other.minHeight, t),
          iconSize: lerpDouble(iconSize, other.iconSize, t),
          titleStyle: TextStyle.lerp(titleStyle, other.titleStyle, t),
          messageStyle: TextStyle.lerp(messageStyle, other.messageStyle, t),
          actionStyle: TextStyle.lerp(actionStyle, other.actionStyle, t),
          infoColor: Color.lerp(infoColor, other.infoColor, t),
          successColor: Color.lerp(successColor, other.successColor, t),
          warningColor: Color.lerp(warningColor, other.warningColor, t),
          errorColor: Color.lerp(errorColor, other.errorColor, t),
          loadingColor: Color.lerp(loadingColor, other.loadingColor, t),
          closeColor: Color.lerp(closeColor, other.closeColor, t),
          focusColor: Color.lerp(focusColor, other.focusColor, t),
        );
}

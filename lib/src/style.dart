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
    this.textSpacing,
    this.minHeight,
    this.iconSize,
    this.icons,
    this.titleStyle,
    this.messageStyle,
    this.actionStyle,
    this.infoColor,
    this.successColor,
    this.warningColor,
    this.errorColor,
    this.loadingColor,
    this.closeColor,
    this.closeIcon,
    this.closeSize,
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
    textSpacing: 2,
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
    closeSize: 18,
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
    textSpacing: 2,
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
    closeSize: 18,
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

  /// Space between the title and the message.
  final double? textSpacing;

  /// The least height of a card.
  final double? minHeight;

  /// The icon's size.
  final double? iconSize;

  /// Icons to use in place of the built-in ones, by kind. They get the kind's colour and [iconSize] from an [IconTheme].
  ///
  /// Kinds that are left out keep theirs. [Chime.icon] wins over these.
  final Map<ChimeKind, Widget>? icons;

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

  /// Replaces the cross on the close button. It gets [closeColor] and [closeSize] from an [IconTheme].
  final Widget? closeIcon;

  /// The size of the cross on the close button.
  final double? closeSize;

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
          textSpacing: other.textSpacing,
          minHeight: other.minHeight,
          iconSize: other.iconSize,
          icons: other.icons == null ? null : {...?icons, ...other.icons!},
          titleStyle: titleStyle?.merge(other.titleStyle) ?? other.titleStyle,
          messageStyle: messageStyle?.merge(other.messageStyle) ?? other.messageStyle,
          actionStyle: actionStyle?.merge(other.actionStyle) ?? other.actionStyle,
          infoColor: other.infoColor,
          successColor: other.successColor,
          warningColor: other.warningColor,
          errorColor: other.errorColor,
          loadingColor: other.loadingColor,
          closeColor: other.closeColor,
          closeIcon: other.closeIcon,
          closeSize: other.closeSize,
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
    double? textSpacing,
    double? minHeight,
    double? iconSize,
    Map<ChimeKind, Widget>? icons,
    TextStyle? titleStyle,
    TextStyle? messageStyle,
    TextStyle? actionStyle,
    Color? infoColor,
    Color? successColor,
    Color? warningColor,
    Color? errorColor,
    Color? loadingColor,
    Color? closeColor,
    Widget? closeIcon,
    double? closeSize,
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
        textSpacing: textSpacing ?? this.textSpacing,
        minHeight: minHeight ?? this.minHeight,
        iconSize: iconSize ?? this.iconSize,
        icons: icons ?? this.icons,
        titleStyle: titleStyle ?? this.titleStyle,
        messageStyle: messageStyle ?? this.messageStyle,
        actionStyle: actionStyle ?? this.actionStyle,
        infoColor: infoColor ?? this.infoColor,
        successColor: successColor ?? this.successColor,
        warningColor: warningColor ?? this.warningColor,
        errorColor: errorColor ?? this.errorColor,
        loadingColor: loadingColor ?? this.loadingColor,
        closeColor: closeColor ?? this.closeColor,
        closeIcon: closeIcon ?? this.closeIcon,
        closeSize: closeSize ?? this.closeSize,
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
          textSpacing: lerpDouble(textSpacing, other.textSpacing, t),
          minHeight: lerpDouble(minHeight, other.minHeight, t),
          iconSize: lerpDouble(iconSize, other.iconSize, t),
          icons: t < .5 ? icons : other.icons,
          titleStyle: TextStyle.lerp(titleStyle, other.titleStyle, t),
          messageStyle: TextStyle.lerp(messageStyle, other.messageStyle, t),
          actionStyle: TextStyle.lerp(actionStyle, other.actionStyle, t),
          infoColor: Color.lerp(infoColor, other.infoColor, t),
          successColor: Color.lerp(successColor, other.successColor, t),
          warningColor: Color.lerp(warningColor, other.warningColor, t),
          errorColor: Color.lerp(errorColor, other.errorColor, t),
          loadingColor: Color.lerp(loadingColor, other.loadingColor, t),
          closeColor: Color.lerp(closeColor, other.closeColor, t),
          closeIcon: t < .5 ? closeIcon : other.closeIcon,
          closeSize: lerpDouble(closeSize, other.closeSize, t),
          focusColor: Color.lerp(focusColor, other.focusColor, t),
        );
}

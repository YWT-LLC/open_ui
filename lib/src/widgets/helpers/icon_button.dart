/* open_ui
 * Copyright (c) 2022 YWT (Empathetech LLC). All rights reserved.
 * See LICENSE for distribution and usage details.
 */

import '../../../open_ui.dart';

import 'package:material_ui/material_ui.dart';

class EzIcon extends StatelessWidget {
  final EzProvider config;
  final IconData? icon;
  final double? size;

  /// Defaults to [EzProvider.primaryFill]
  final EzSwitchColor? fill;

  final List<Shadow>? shadows;
  final String? semanticLabel;
  final TextDirection? textDirection;
  final bool? applyTextScaling;
  final BlendMode? blendMode;

  /// [Icon] wrapper that responds to [EzProvider.iconSize] and supports [Gradient]s
  const EzIcon(
    this.config,
    this.icon, {
    super.key,
    this.size,
    this.fill,
    this.shadows,
    this.semanticLabel,
    this.textDirection,
    this.applyTextScaling,
    this.blendMode,
  });

  @override
  Widget build(BuildContext context) {
    final Icon toReturn = Icon(
      icon,
      size: size ?? config.iconSize,
      color: fill?.color,
      shadows: shadows,
      semanticLabel: semanticLabel,
      textDirection: textDirection,
      applyTextScaling: applyTextScaling,
      blendMode: blendMode,
    );
    final Gradient? gradient = (fill ?? config.primaryFill).gradient;

    return (gradient == null)
        ? toReturn
        : ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (Rect bounds) => gradient.createShader(bounds),
            child: toReturn,
          );
  }
}

class EzIconTouch extends StatelessWidget {
  final EzProvider config;
  final IconData? icon;
  final Widget? kid;
  final double? iconSize;
  final EdgeInsets? padding;
  final EzSwitchColor? iconFill;
  final EzSwitchColor? backgroundFill;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final bool enabled;
  final String tooltip;

  /// Functionally an icon button, but not an [IconButton]
  const EzIconTouch(
    this.config, {
    super.key,
    this.icon,
    this.kid,
    this.iconSize,
    this.padding,
    this.iconFill,
    this.backgroundFill,
    this.onPressed,
    this.onLongPress,
    this.enabled = true,
    required this.tooltip,
  }) : assert((icon == null) != (kid == null), 'Provide icon or kid, not both');

  @override
  Widget build(BuildContext context) => enabled
      ? Tooltip(
          message: tooltip,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: onPressed,
            onLongPress: onLongPress,
            child: Container(
              padding: padding ?? EzInsets.wrap(config.padding),
              decoration: config.boxDeco(
                fill: backgroundFill,
                shape: BoxShape.circle,
              ),
              child: kid ?? EzIcon(config, icon, fill: iconFill),
            ),
          ),
        )
      : Tooltip(
          message: tooltip,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: doNothing,
            onLongPress: doNothing,
            child: Container(
              padding: padding ?? EzInsets.wrap(config.padding),
              decoration: config.boxDeco(
                fill: backgroundFill,
                shape: BoxShape.circle,
              ),
              child: kid ?? EzIcon(config, icon, fill: config.outlineFiller),
            ),
          ),
        );
}

class EzIconButton extends StatelessWidget {
  final EzProvider config;
  final Widget icon;
  final double? iconSize;

  /// Optional override, defaults to [EzProvider.surfaceFill]
  final EzSwitchColor? backgroundFill;

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final String tooltip;

  /// Uses disabled styling and sets [onPressed] and [onLongPress] to [doNothing] when false
  final bool enabled;

  /// Switches to disabled styling when true
  /// [onPressed] is unchanged
  final bool fauxDisabled;

  /// Clobbers [enabled], [fauxDisabled], and [backgroundFill] style changes (style only)
  final ButtonStyle? style;

  /// [IconButton] wrapper with custom styling and [Gradient] support
  const EzIconButton(
    this.config, {
    super.key,
    required this.icon,
    this.iconSize,
    this.backgroundFill,
    this.onPressed,
    this.onLongPress,
    required this.tooltip,
    this.enabled = true,
    this.fauxDisabled = false,
    this.style,
  });

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: enabled ? onPressed : doNothing,
        onLongPress: enabled ? onLongPress : doNothing,
        tooltip: tooltip,
        style: style ??
            ((!enabled || fauxDisabled)
                ? IconButton.styleFrom(
                    foregroundColor: config.outline,
                    side: config.borderSide(fill: config.outlineVariantFill),
                    overlayColor: config.outline,
                    shadowColor: Colors.transparent,
                  ).copyWith(
                    backgroundBuilder: config.smartLayer(
                      fill: backgroundFill,
                      border: config.boxBorder(fill: config.outlineVariantFill),
                    ),
                  )
                : IconButton.styleFrom().copyWith(
                    backgroundBuilder: config.smartLayer(
                      fill: backgroundFill,
                      border: config.boxBorder(),
                    ),
                  )),
        icon: icon,
        iconSize: iconSize ?? config.iconSize,
      );
}

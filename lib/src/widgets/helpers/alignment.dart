/* open_ui
 * Copyright (c) 2022 YWT (Empathetech LLC). All rights reserved.
 * See LICENSE for distribution and usage details.
 */

import '../../../open_ui.dart';

import 'package:material_ui/material_ui.dart';

class EzCol extends Column {
  const EzCol({
    super.key,
    super.mainAxisAlignment,
    super.mainAxisSize = MainAxisSize.min,
    super.crossAxisAlignment,
    super.textDirection,
    super.verticalDirection,
    super.textBaseline,
    super.spacing,
    super.children,
  });
}

class EzWrap extends Wrap {
  final EzProvider config;
  final double? spacingOvr;
  final double? runSpacingOvr;

  EzWrap(
    this.config, {
    super.key,
    super.direction,
    super.alignment = WrapAlignment.center,
    this.spacingOvr,
    super.runAlignment = WrapAlignment.center,
    this.runSpacingOvr,
    super.crossAxisAlignment = WrapCrossAlignment.center,
    super.textDirection,
    super.verticalDirection,
    super.clipBehavior,
    super.children,
  }) : super(
          spacing: spacingOvr ?? config.spacing,
          runSpacing: runSpacingOvr ?? config.spacing,
        );
}

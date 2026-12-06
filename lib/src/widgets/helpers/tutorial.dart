/* open_ui
 * Copyright (c) 2022 YWT (Empathetech LLC). All rights reserved.
 * See LICENSE for distribution and usage details.
 */

import '../../../open_ui.dart';

import 'package:material_ui/material_ui.dart';

class EzTutorial extends StatelessWidget {
  final EzProvider config;
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final Widget? title;
  final String content;
  final String? contentSemantics;
  final String nextMessage;
  final String? nextSemantics;
  final void Function() onNext;
  final String? backMessage;
  final String? backSemantics;
  final void Function()? onBack;

  /// [AlertDialog] wrapped in a [SelectionArea] and [Positioned] widget
  /// Pairs well with [OverlayPortal] for displaying tutorials
  const EzTutorial(
    this.config, {
    super.key,
    this.top,
    this.bottom,
    this.left,
    this.right,
    this.title,
    required this.content,
    this.contentSemantics,
    required this.nextMessage,
    this.nextSemantics,
    required this.onNext,
    this.backMessage,
    this.backSemantics,
    this.onBack,
  }) : assert((backMessage == null) == (onBack == null),
            'onBack and backMessage must be provided together');

  @override
  Widget build(BuildContext context) => Positioned(
        top: top,
        bottom: bottom,
        left: left,
        right: right,
        child: SelectionArea(
          child: AlertDialog(
            // Title
            title: title,
            titlePadding: EdgeInsets.symmetric(
              horizontal: config.marginVal,
              vertical: config.spacing / 2,
            ),

            // Content
            content: Text(content, semanticsLabel: contentSemantics, textAlign: TextAlign.center),
            contentPadding: EdgeInsets.symmetric(
              horizontal: config.marginVal,
              vertical: config.spacing / 2,
            ),

            // Actions
            actions: <Widget>[
              EzAction(
                config,
                text: nextMessage,
                semantics: nextSemantics,
                onPressed: onNext,
              ),
              if (onBack != null)
                EzAction(
                  config,
                  text: backMessage!,
                  semantics: backSemantics,
                  onPressed: onBack!,
                ),
            ],
            actionsAlignment: onBack == null
                ? (config.isLefty ? MainAxisAlignment.start : MainAxisAlignment.end)
                : MainAxisAlignment.spaceBetween,

            // General
            iconPadding: EdgeInsets.zero,
            buttonPadding: EdgeInsets.zero,
            insetPadding: EdgeInsets.all(config.marginVal),
            actionsPadding: EzInsets.wrap(config.spacing),
          ),
        ),
      );
}

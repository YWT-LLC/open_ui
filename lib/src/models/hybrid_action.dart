/* open_ui
 * Copyright (c) 2022 YWT (Empathetech LLC). All rights reserved.
 * See LICENSE for distribution and usage details.
 */

import 'package:open_ui/open_ui.dart';
import 'package:material_ui/material_ui.dart';

class EzHybridAction {
  final String label;
  final IconData icon;
  final void Function()? onPressed;
  final MenuController? menuController;
  final List<Widget>? menuChildren;

  const EzHybridAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.menuController,
    this.menuChildren,
  }) : assert(
          (menuController == null) == (menuChildren == null),
          'If MenuController is provided, MenuChildren must be. Y vice versa.',
        );

  static Iterable<Widget> toFABs(EzProvider config, List<EzHybridAction> actions) => actions
          .where((EzHybridAction action) => action.onPressed != null)
          .map((EzHybridAction action) {
        final Widget core = Padding(
          padding: EdgeInsets.only(top: config.spacing),
          child: FloatingActionButton(
            heroTag: '${action.label}_FAB',
            onPressed: action.onPressed,
            tooltip: action.label,
            child: EzIcon(config, action.icon),
          ),
        );

        return action.menuController == null
            ? core
            : MenuAnchor(
                controller: action.menuController!,
                menuChildren: action.menuChildren!,
                child: core,
              );
      });

  static Iterable<Widget> toAppBar(EzProvider config, List<EzHybridAction> actions) =>
      actions.map((EzHybridAction action) {
        final Widget core = Padding(
            padding: EdgeInsets.symmetric(horizontal: config.spacing / 2),
            child: EzTextIconButton(
              config,
              label: action.label,
              icon: EzIcon(config, action.icon),
              onPressed: action.onPressed,
            ));

        return action.menuController == null
            ? core
            : MenuAnchor(
                controller: action.menuController!,
                menuChildren: action.menuChildren!,
                child: core,
              );
      });
}

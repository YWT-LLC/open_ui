/* open_ui
 * Copyright (c) 2022 YWT (Empathetech LLC). All rights reserved.
 * See LICENSE for distribution and usage details.
 */

import '../../open_ui.dart';
import 'package:ywt_private/ywt_private.dart' as ywt;

import 'dart:io';
import 'dart:math';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:country_flags/country_flags.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_localized_locales/flutter_localized_locales.dart';

import 'helpers_io.dart' if (dart.library.html) 'helpers_web.dart';

//* Aliases *//

/// Wide check, true if granted, limited, or provisional
bool allowedPermCheck(PermissionStatus? status) => switch (status) {
      PermissionStatus.granted || PermissionStatus.limited || PermissionStatus.provisional => true,
      _ => false,
    };

/// Where to find saved files on the current [TargetPlatform]
String archivePath() => switch (EzManager.platform) {
      TargetPlatform.android =>
        'Root > Android > Data > ${EzManager.androidPackage ?? 'com.example.app'} > files',
      TargetPlatform.iOS => 'Files > Browse > ${EzManager.appName}',
      _ => 'Downloads',
    };

/// More readable than...
/// FocusScope.of(context).unfocus();
void closeKeyboard(BuildContext context) => FocusScope.of(context).unfocus();

/// Wide check, true if denied, restricted, or permanently denied, or null
bool deniedPermCheck(PermissionStatus? status) => switch (status) {
      PermissionStatus.denied ||
      PermissionStatus.permanentlyDenied ||
      PermissionStatus.restricted ||
      null =>
        true,
      _ => false,
    };

/// Is there a required [Function] that you wish was optional?
/// Then [doNothing]!
void doNothing() {}

/// Get the current [TargetPlatform]; "slow" but reliable
/// Alias exists for [kIsWeb] support
TargetPlatform getBasePlatform() => getHostPlatform();

/// More readable than...
/// MediaQuery.of(context).size.height
double heightOf(BuildContext context) => MediaQuery.of(context).size.height;

/// Alias for [MediaQuery] brightness check
bool isDarkTheme(BuildContext context) =>
    MediaQuery.of(context).platformBrightness == Brightness.dark;

/// Alias exists for [kIsWeb] support
bool isMobile() => mobileCheck();

/// [SafeArea] top padding
double safeTop(BuildContext context) => MediaQuery.of(context).padding.top;

/// [SafeArea] bottom padding
double safeBottom(BuildContext context) => MediaQuery.of(context).padding.bottom;

/// Set a min [size] for the application window
Future<void> setMinWindow({Size size = const Size(500, 500)}) async {
  if (!kIsWeb && !isMobile()) {
    final Window window = WindowManager.instance.getCurrent()!;

    window.minimumSize = const Size(500, 500).toNative();
    window.show();
    window.focus();
  }
}

/// Button combo for taking a screenshot on the current (desktop) [TargetPlatform]
/// Defaults to an empty string on mobile (and unknown) platforms
String screenshotHint() => switch (EzManager.platform) {
      TargetPlatform.linux ||
      TargetPlatform.fuchsia ||
      TargetPlatform.windows =>
        ' (Alt + Print Screen)',
      TargetPlatform.macOS => ' (Command + Shift + 5)',
      _ => '',
    };

/// Open/close a [MenuController]
void toggleMenu(MenuController c) => c.isOpen ? c.close() : c.open();

/// Wait for a desired number of [seconds]
Future<void> wait(int seconds) => Future<void>.delayed(Duration(seconds: seconds));

/// More readable than...
/// MediaQuery.of(context).size.width
double widthOf(BuildContext context) => MediaQuery.of(context).size.width;

//* Custom functions *//

Future<void> ezConfigLoader(
  EzProvider config, {
  required BuildContext context,
  Future<void> Function()? extra,
}) async {
  final PlatformFile? result = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: <String>['json'],
  );

  try {
    if (result != null && result.path != null) {
      if (kIsWeb) {
        final Uint8List fileBytes = await result.readAsBytes();

        final String fileContent = utf8.decode(fileBytes);
        await EzManager.loadConfig(config, toLoad: jsonDecode(fileContent));
      } else {
        final String filePath = result.path!;
        final String fileContent = await File(filePath).readAsString();

        await EzManager.loadConfig(config, toLoad: jsonDecode(fileContent));

        if (context.mounted) {
          String? darkPath;
          String? lightPath;

          final bool? save = await showDialog(
            context: context,
            builder: (BuildContext dCon) => StatefulBuilder(builder: (_, StateSetter setDialog) {
              return EzAlertDialog(
                config,
                title: Text(config.ezL10n.ssImageToo, textAlign: TextAlign.center),
                contents: <Widget>[
                  EzElevatedIconButton(
                    config,
                    label: config.ezL10n.gDarkTheme,
                    icon: EzIcon(config, darkPath == null ? Icons.question_mark : Icons.check),
                    onPressed: () async {
                      darkPath = await ezImagePicker(config,
                          context: context, source: ImageSource.gallery);
                      if (dCon.mounted) setDialog(() {});
                    },
                    onLongPress: () => setDialog(() => darkPath = null),
                  ),
                  config.spacer,
                  EzElevatedIconButton(
                    config,
                    label: config.ezL10n.gLightTheme,
                    icon: EzIcon(config, lightPath == null ? Icons.question_mark : Icons.check),
                    onPressed: () async {
                      lightPath = await ezImagePicker(config,
                          context: context, source: ImageSource.gallery);
                      if (dCon.mounted) setDialog(() {});
                    },
                    onLongPress: () => setDialog(() => lightPath = null),
                  ),
                ],
                actions: <EzAction>[
                  EzAction(
                    config,
                    text: config.ezL10n.gNo,
                    onPressed: Navigator.of(dCon).pop,
                  ),
                  EzAction(
                    config,
                    text: config.ezL10n.gSave,
                    onPressed: () => Navigator.of(dCon).pop(true),
                  ),
                ],
                needsClose: false,
              );
            }),
          );

          if (save == true) {
            if (darkPath != null) await EzManager.setString(darkBackgroundImageKey, darkPath!);
            if (lightPath != null) await EzManager.setString(lightBackgroundImageKey, lightPath!);
          }
        }
      }
    }
  } catch (e) {
    (context.mounted)
        ? ezLogAlert(config, context: context, message: e.toString())
        : ezLog(e.toString());
    return;
  }

  await config.rebuildUI(changes: extra);
}

/// Close any open modals or dialogs
/// Automatically consumed by [EzProvider.rebuildUI]
void ezCloseAll() {
  final NavigatorState? state = ezRootNav.currentState;
  if (state == null) return;

  if (state.canPop()) state.popUntil((Route<dynamic> route) => route is PageRoute<dynamic>);
}

/// Wraps a [ColorPicker] in an [EzAlertDialog]
Future<String?> ezColorPicker(
  EzProvider config, {
  required BuildContext context,
  String? title,
  required String picking,
  bool allowGradient = true,
}) async {
  // Define modal data //

  final double iconRadius = config.iconSize / 2;

  late EzSwitchColor preview;
  late bool gradient;

  late List<Color> gradients;
  late AlignmentGeometry beginDir;
  late AlignmentGeometry endDir;

  final MenuController beginMenu = MenuController();
  final MenuController endMenu = MenuController();

  final List<List<(Alignment, String)>> dirGrid = <List<(Alignment, String)>>[
    <(Alignment, String)>[
      (Alignment.topLeft, config.ezL10n.gTopLeft),
      (Alignment.topCenter, config.ezL10n.gTopCenter),
      (Alignment.topRight, config.ezL10n.gTopRight),
    ],
    <(Alignment, String)>[
      (Alignment.centerLeft, config.ezL10n.gCenterLeft),
      (Alignment.center, config.ezL10n.gCenter),
      (Alignment.centerRight, config.ezL10n.gCenterRight),
    ],
    <(Alignment, String)>[
      (Alignment.bottomLeft, config.ezL10n.gBottomLeft),
      (Alignment.bottomCenter, config.ezL10n.gBottomCenter),
      (Alignment.bottomRight, config.ezL10n.gBottomRight),
    ],
  ];

  Widget dirMenu({
    required MenuController controller,
    required AlignmentGeometry selected,
    required Widget icon,
    required String tooltip,
    required void Function(Alignment choice) onSelected,
  }) =>
      MenuAnchor(
        controller: controller,
        style: MenuStyle(
          padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(EdgeInsets.all(config.spacing / 2)),
        ),
        menuChildren: <Widget>[
          for (final List<(Alignment, String)> row in dirGrid)
            EzRow(config, reverseHands: false, children: <Widget>[
              for (final (Alignment align, String label) in row)
                IconButton(
                  icon: EzIcon(
                    config,
                    align == selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  ),
                  tooltip: label,
                  onPressed: () {
                    onSelected(align);
                    controller.close();
                  },
                ),
            ]),
        ],
        builder: (_, __, ___) => EzIconButton(
          config,
          icon: icon,
          tooltip: tooltip,
          onPressed: () => toggleMenu(controller),
        ),
      );

  Positioned iconPosition({
    required AlignmentGeometry align,
    required Widget icon,
    required double height,
    required double width,
  }) =>
      switch (align) {
        // Bottom
        Alignment.bottomCenter => Positioned(
            bottom: 0,
            left: width / 2 - config.padding,
            child: icon,
          ),
        Alignment.bottomLeft => Positioned(bottom: 0, left: 0, child: icon),
        Alignment.bottomRight => Positioned(bottom: 0, right: 0, child: icon),

        // Center
        Alignment.center => Positioned(
            top: height / 2 - config.padding,
            left: width / 2 - config.padding,
            child: icon,
          ),
        Alignment.centerLeft => Positioned(
            top: height / 2 - config.padding,
            left: 0,
            child: icon,
          ),
        Alignment.centerRight => Positioned(
            top: height / 2 - config.padding,
            right: 0,
            child: icon,
          ),

        // Top
        Alignment.topCenter => Positioned(
            top: 0,
            left: width / 2 - config.padding,
            child: icon,
          ),
        Alignment.topLeft => Positioned(top: 0, left: 0, child: icon),
        Alignment.topRight => Positioned(top: 0, right: 0, child: icon),
        AlignmentGeometry() => Positioned(top: 0, child: icon),
      };

  // Define modal functions //

  void initPreview() {
    if (allowGradient && picking.contains(colorSplit)) {
      preview = EzSwitchColor(gradient: ezLGFromString(picking));
      gradient = true;

      gradients = preview.gradient!.colors;
      beginDir = preview.gradient!.begin;
      endDir = preview.gradient!.end;
    } else {
      preview = EzSwitchColor(
          color: Color(int.tryParse(picking) ?? (config.isDark ? ywt.blackHex : ywt.whiteHex)));
      gradient = false;

      gradients = <Color>[];
      beginDir = Alignment.centerLeft;
      endDir = Alignment.centerRight;
    }
  }

  initPreview();

  final bool? confirmed = await ezModal<bool>(
    config,
    enableDrag: false,
    isDismissible: false,
    showDragHandle: false,
    context: context,
    builder: (BuildContext mCon) => StatefulBuilder(builder: (_, StateSetter setModal) {
      void localChange(Color color) => setModal(() => preview = EzSwitchColor(color: color));

      // Return the modal //

      Widget colorPicker() => ColorPicker(
            color: preview.asColor,
            columnSpacing: config.spacing,
            copyPasteBehavior: const ColorPickerCopyPasteBehavior(
              pasteButton: true,
            ),
            enableOpacity: true,
            mainAxisSize: MainAxisSize.min,
            onColorChanged: localChange,
            onColorChangeEnd: localChange,
            opacityThumbRadius: max(12.0, min(config.padding, 30.0)),
            opacityTrackHeight: min(config.padding * 2, 50.0),
            padding: EdgeInsets.zero,
            pickersEnabled: const <ColorPickerType, bool>{
              ColorPickerType.both: false,
              ColorPickerType.primary: false,
              ColorPickerType.accent: false,
              ColorPickerType.bw: false,
              ColorPickerType.custom: false,
              ColorPickerType.customSecondary: false,
              ColorPickerType.wheel: true,
            },
            runSpacing: config.spacing / 2,
            showColorCode: true,
            spacing: config.spacing / 2,
            toolbarSpacing: config.spacing / 2,
          );

      return ezModalScroll(
        config,
        children: <Widget>[
          // Gradient flip
          EzHeader(config),
          if (allowGradient) ...<Widget>[
            EzFlipFlop(
              config,
              init: gradient,
              onLabel: config.ezL10n.gGradient,
              offLabel: config.ezL10n.gSingle,
              onChanged: (bool choice) => setModal(() => gradient = choice),
            ),
            config.spacer,
          ],

          // The magic
          gradient
              ? Container(
                  constraints: BoxConstraints.tight(Size(
                    ScreenSize.small.size,
                    330 + config.padding + config.iconSize + (config.spacing * 5),
                  )),
                  child: Stack(children: <Widget>[
                    Positioned.fill(child: EzScrollView(config, child: colorPicker())),

                    // Add gradient color
                    Positioned(
                      top: config.spacing + config.padding + config.iconSize,
                      right: 0,
                      child: EzIconButton(
                        config,
                        icon: EzIcon(config, Icons.add),
                        tooltip: config.ezL10n.csBuildGradient,
                        onPressed: () => setModal(() => gradients.add(preview.asColor)),
                      ),
                    ),
                  ]),
                )
              : Container(
                  constraints: BoxConstraints(maxWidth: ScreenSize.small.size),
                  child: colorPicker(),
                ),

          // Gradient settings
          EzAnimVis(
            config,
            visible: gradient,
            mod: 0.75,
            forceFade: true,
            forceType: EzTransitionType.zoom,
            kid: EzCol(children: <Widget>[
              config.margin,

              // Curr colors
              SizedBox(
                height: (iconRadius + config.padding) * 2 + config.spacing,
                child: ReorderableListView(
                  shrinkWrap: true,
                  scrollDirection: Axis.horizontal,
                  onReorderItem: (int oldIndex, int newIndex) {
                    if (oldIndex == newIndex) return;

                    final List<Color> update = List<Color>.from(gradients);
                    final Color element = update.removeAt(oldIndex);
                    update.insert(newIndex, element);

                    setModal(() => gradients = update);
                  },
                  children: gradients
                      .asMap()
                      .entries
                      .map((MapEntry<int, Color> entry) => Tooltip(
                            key: ValueKey<int>(entry.key),
                            message: config.ezL10n.csGradientHint,
                            child: InkWell(
                              onTap: () => localChange(entry.value),
                              onLongPress: () => setModal(() => gradients.removeAt(entry.key)),
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: config.spacing / 2,
                                  right: config.spacing / 2,
                                  bottom: config.spacing,
                                ),
                                child: entry.value == Colors.transparent
                                    ? EzAvatar(
                                        config,
                                        fill: config.surfaceFill,
                                        foregroundColor: config.onSurface,
                                        radius: iconRadius + config.padding,
                                        child: EzIcon(config, Icons.visibility_off),
                                      )
                                    : EzAvatar(
                                        config,
                                        fill: EzSwitchColor(color: entry.value),
                                        radius: iconRadius + config.padding,
                                      ),
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ),

              // Preview
              EzAnimSwitch(
                config,
                mod: 0.75,
                child: (gradients.length >= 2)
                    ? Container(
                        constraints: BoxConstraints.tight(Size(
                          widthOf(context) / 2,
                          heightOf(context) / 4,
                        )),
                        child: Stack(children: <Widget>[
                          // Ze gradient
                          Positioned.fill(
                            child: Container(
                              key: UniqueKey(),
                              decoration: BoxDecoration(
                                border: config.boxBorder(fill: config.outlineFiller),
                                borderRadius: EzButtonShape.roundRect.radius,
                                gradient: LinearGradient(
                                  begin: beginDir,
                                  end: endDir,
                                  colors: gradients,
                                ),
                              ),
                            ),
                          ),

                          // Begin dir
                          iconPosition(
                            align: beginDir,
                            icon: dirMenu(
                              controller: beginMenu,
                              selected: beginDir,
                              icon: EzIcon(config, Icons.start),
                              tooltip: config.ezL10n.csStartDir,
                              onSelected: (Alignment choice) => setModal(() => beginDir = choice),
                            ),
                            height: heightOf(context) / 4,
                            width: widthOf(context) / 3,
                          ),

                          // End dir
                          iconPosition(
                            align: endDir,
                            icon: dirMenu(
                              controller: endMenu,
                              selected: endDir,
                              icon: EzIcon(config, Icons.flag),
                              tooltip: config.ezL10n.csEndDir,
                              onSelected: (Alignment choice) => setModal(() => endDir = choice),
                            ),
                            height: heightOf(context) / 4,
                            width: widthOf(context) / 3,
                          ),
                        ]),
                      )
                    : EzText(
                        config,
                        text: config.ezL10n.csAddMore,
                        style: config.bodyStyle,
                        textAlign: TextAlign.center,
                      ),
              ),
            ]),
          ),
          config.spacer,

          // Exit options
          EzRow(
            config,
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              EzTextIconButton(
                config,
                icon: EzIcon(config, Icons.cancel),
                label: config.ezL10n.gCancel,
                onPressed: () {
                  initPreview();
                  setModal(() {});
                  if (mCon.mounted) Navigator.of(mCon).pop(false);
                },
              ),
              config.rowSpacer,
              EzTextIconButton(
                config,
                enabled: (gradients.length >= 2) || !gradient,
                icon: EzIcon(config, Icons.check),
                label: config.ezL10n.gApply,
                onPressed: () => Navigator.of(mCon).pop(true),
              ),
            ],
          ),
          EzKeyboardSpacer(config.spacing * 2),
        ],
      );
    }),
  );

  return (confirmed == true)
      ? gradient
          ? ezLGToString(LinearGradient(
              begin: beginDir,
              end: endDir,
              colors: gradients,
            ))
          : preview.asColor.toARGB32().toString()
      : null;
}

/// Returns an appropriate width for a [DropdownMenu]
double ezDropdownWidth(EzProvider config, {required BuildContext context, required String entry}) =>
    2 * config.marginVal +
    ezTextSize(
      config,
      text: entry,
      style: config.bodyStyle,
      textScaler: MediaQuery.textScalerOf(context),
    ).width +
    config.padding +
    max(config.padding + config.iconSize, kMinInteractiveDimension);

/// [Duration] with milliseconds [base]
/// Provide [mod] to adjust the duration, relative to the base value
/// Sometimes [Duration.zero] breaks things, so use [nonZero] for a 1 millisecond [Duration]
Duration ezDuration(
  int base, {
  double mod = 1.0,
  bool nonZero = false,
}) =>
    Duration(milliseconds: max((base * mod).toInt(), nonZero ? 1 : 0));

Widget ezFlag(EzProvider config, {required Locale locale, bool inDistress = false}) {
  // Fix language code != flag code
  switch (locale.languageCode) {
    case 'fil':
      locale = const Locale('tl'); // Filipino to Tagalog
      break;

    default:
      break;
  }

  final double flagPadding = config.iconSize + config.padding;
  final Widget flag = (locale.countryCode == null)
      ? CountryFlag.fromLanguageCode(
          locale.languageCode,
          theme: ImageTheme(
            width: flagPadding,
            height: flagPadding,
            shape: const Circle(),
          ),
        )
      : CountryFlag.fromCountryCode(
          locale.countryCode!,
          theme: ImageTheme(
            width: flagPadding,
            height: flagPadding,
            shape: const Circle(),
          ),
        );

  return inDistress ? Transform.rotate(angle: pi, child: flag) : flag;
}

/// Scale Widgets based on IconSize
/// For Widgets that don't do it automatically, like [Radio] and [Checkbox]
double ezIconRatio(EzProvider config) => max(
      config.iconSize / EzManager.getDefault(config.isDark ? darkIconSizeKey : lightIconSizeKey),
      config.padding / EzManager.getDefault(config.isDark ? darkPaddingKey : lightPaddingKey),
    );

/// Recommended size for an image
/// Starts with 160.0, chosen by visual inspection
/// Then, applies [MediaQuery] and/or [ezIconRatio] based scaling
double ezImageSize(EzProvider config, {required BuildContext context}) =>
    MediaQuery.textScalerOf(context).scale(160.0) * ezIconRatio(config);

/// Get a locale from a locale code [String]
/// Does ZERO validation! You need to validate the format elsewhere/outside
Locale ezLocale(String code) {
  final List<String> parts = code.split('_');
  return (parts.length > 1) ? Locale(parts[0], parts[1]) : Locale(code);
}

/// Get the human readable name for [locale]
String ezLocaleName(Locale locale, BuildContext context) {
  final String? attempt = LocaleNames.of(context)?.nameOf(locale.languageCode);
  if (attempt != null) return attempt;

  switch (locale) {
    case filipino:
      return 'Filipino';
    case creole:
      return 'Creole';
    default:
      return 'Language';
  }
}

/// Required if you want to use Haitian Creole (ht)
Set<LocalizationsDelegate<dynamic>> ezLocalizationsDelegates(
  List<LocalizationsDelegate<dynamic>> local,
) =>
    <LocalizationsDelegate<dynamic>>{
      CreoleCupertinoLocalizations.delegate,
      CreoleMaterialLocalizations.delegate,
      const CreoleWidgetsLocalizationsDelegate(),
      ...GlobalMaterialLocalizations.delegates,
      ...local,
      const LocaleNamesLocalizationsDelegate(),
      ...OUILang.localizationsDelegates,
    };

/// [ezLog] the passed message and display an [EzAlertDialog] to notify the user
void ezLogAlert(
  EzProvider config, {
  required BuildContext context,
  String? title,
  required String message,
  List<Widget>? customActions,
  bool needsClose = true,
}) {
  ezLog(message);

  return unawaited(
    showDialog(
      context: context,
      builder: (_) => EzAlertDialog(
        config,
        title: Text(title ?? config.ezL10n.gAttention, textAlign: TextAlign.center),
        contents: <Widget>[Text(message, textAlign: TextAlign.center)],
        actions: customActions,
        needsClose: needsClose,
      ),
    ),
  );
}

/// Disable screen interaction while [changes] are taking place
Future<void> ezNoTouch(EzProvider? config, Future<dynamic> Function() changes) async {
  unawaited(
    ezRootNav.currentState!.push(
      // Open progress layer
      PageRouteBuilder<Widget>(
        opaque: false,
        transitionsBuilder: (_, __, ___, Widget child) => child,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, __, ___) => config == null
            ? Container(
                constraints: BoxConstraints.tight(Size.infinite),
                color: Colors.black.withValues(alpha: 0.5),
                child: const CircularProgressIndicator(),
              )
            : Container(
                constraints: BoxConstraints.tight(Size.infinite),
                decoration: config.boxDeco(opacity: 0.5),
                child: EzLoadingGlass(ywt.EzLoadingIndicator(
                  iconSize: config.iconSize,
                  padding: config.padding,
                  semantics: config.ezL10n.gLoadingAnim,
                  colorScheme: config.theme.colorScheme,
                )),
              ),
      ),
    ),
  );

  await changes();
  ezRootNav.currentState!.pop();
}

/// A [Page] animator based on [EzProvider]
Page<dynamic> ezPageBuilder(
  EzProvider config,
  BuildContext context,
  GoRouterState state,
  Widget child, {
  Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)? transitionsBuilder,
}) =>
    CustomTransitionPage<dynamic>(
      key: state.pageKey,
      transitionsBuilder: transitionsBuilder ??
          (BuildContext c, Animation<double> a, Animation<double> aa, Widget w) =>
              ezTransitionsBuilder(config, c, a, aa, w),
      transitionDuration: ezDuration(config.animDur),
      reverseTransitionDuration: ezDuration(config.animDur),
      child: switch (EzManager.platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (DragEndDetails details) {
              if (details.primaryVelocity != null &&
                  details.primaryVelocity! > (ezSwipeV * 1.5) &&
                  (ezRootNav.currentState?.canPop() ?? false)) {
                ezRootNav.currentState!.pop();
              }
            },
            child: child,
          ),
        _ => child,
      },
    );

/// Returns the app's current [Locale] and it's corresponding [OUILang]
Future<(Locale, OUILang)> ezStoredL10n() async {
  final List<String>? localeData = EzManager.get(appLocaleKey);
  if (localeData == null || localeData.isEmpty) {
    return (EzManager.localeFallback, EzManager.l10nFallback);
  }

  final String languageCode = localeData[0];
  final String? countryCode = (localeData.length > 1) ? localeData[1] : null;
  final Locale locale =
      (countryCode != null) ? Locale(languageCode, countryCode) : Locale(languageCode);

  late final OUILang el10n;
  try {
    el10n = await OUILang.delegate.load(locale);
  } catch (_) {
    el10n = EzManager.l10nFallback;
  }

  return (locale, el10n);
}

/// threeQs = [widthOf] context * 0.75
/// min: threeQs, max: min(threeQs, [ScreenSize.small])
BoxConstraints ezTextFieldConstraints(BuildContext bc, {double ratio = 0.75}) {
  final double chunk = widthOf(bc) * ratio;

  return BoxConstraints(
    minWidth: min(chunk, ScreenSize.small.size),
    maxWidth: min(chunk, ScreenSize.small.size),
  );
}

/// [OUILang.gBothThemes], [OUILang.gDarkTheme], or [OUILang.gLightTheme]
/// Based on [EzManager.updateBoth] && [EzProvider.isDark]
String ezThemeString(EzProvider config,
        {required bool bothable}) =>
    ((bothable && EzManager.updateBoth)
            ? (config.locale.languageCode == english.languageCode
                ? "${config.ezL10n.gBothThemes}'"
                : config.ezL10n.gBothThemes)
            : (config.isDark ? config.ezL10n.gDarkTheme : config.ezL10n.gLightTheme))
        .toLowerCase();

/// Calculate a recommended [AppBar.toolbarHeight]
/// max([ezTextSize] + 2 * [EzManager.get]marginKey, [kMinInteractiveDimension])
double ezToolbarHeight(
  EzProvider config, {
  required BuildContext context,
  required String title,
  bool includeIconButton = true,
  TextStyle? style,
}) =>
    max(
      ezTextSize(
        config,
        text: title,
        style: style ?? config.theme.appBarTheme.titleTextStyle,
        textScaler: MediaQuery.textScalerOf(context),
      ).height,
      includeIconButton
          ? max(config.iconSize + config.padding, kMinInteractiveDimension)
          : kMinInteractiveDimension,
    ) +
    config.marginVal;

/// [Page] animator based on [EzProvider]
Widget ezTransitionsBuilder(
  EzProvider config,
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child, {
  EzTransitionType? forceType,
  bool? forceFade,
  bool reverse = false,
}) =>
    ezTransitionBuilder(
      config,
      animation,
      child,
      forceType: forceType,
      forceFade: forceFade,
      reverse: reverse,
    );

/// Animator based on [EzProvider]
Widget ezTransitionBuilder(
  EzProvider config,
  Animation<double> animation,
  Widget child, {
  EzTransitionType? forceType,
  bool? forceFade,
  bool reverse = false,
}) {
  // Check for no animation
  if (config.animDur < 1) return child;

  Widget smartFade(Widget child) => (forceFade ?? config.fadedTransition)
      ? FadeTransition(opacity: animation, child: child)
      : child;
  final double mod = reverse ? -1.0 : 1.0;

  switch (forceType ?? config.transitionType) {
    // System
    case EzTransitionType.system:
      switch (EzManager.platform) {
        // Android -> Zoom
        case TargetPlatform.android:
          return ScaleTransition(
            scale: Tween<double>(
              begin: reverse ? 2.0 : 0.0,
              end: 1.0,
            ).animate(CurvedAnimation(parent: animation, curve: config.animCurve)),
            child: smartFade(child),
          );

        // Other (web is auto-none) -> Horizontal slide
        default:
          return SlideTransition(
            position: Tween<Offset>(
              begin: Offset((config.isLTR ? 1.0 : -1.0) * mod, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: config.animCurve)),
            child: smartFade(child),
          );
      }

    // Horizontal turn
    case EzTransitionType.turnX:
      return AnimatedBuilder(
        animation: animation,
        builder: (_, __) => config.isLTR
            ? Transform(
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0001)
                  ..rotateY((1 - animation.value) * (pi / 2) * mod),
                alignment: Alignment.centerLeft,
                child: smartFade(child),
              )
            : Transform(
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0001)
                  ..rotateY((1 - animation.value) * -(pi / 2) * mod),
                alignment: Alignment.centerRight,
                child: smartFade(child),
              ),
        child: child,
      );

    // Vertical turn
    case EzTransitionType.turnY:
      return AnimatedBuilder(
        animation: animation,
        builder: (_, __) => Transform(
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0001)
            ..rotateX((1 - animation.value) * -(pi / 2) * mod),
          alignment: Alignment.topCenter,
          child: smartFade(child),
        ),
        child: child,
      );

    // Rotate
    case EzTransitionType.rotate:
      return RotationTransition(
        turns: Tween<double>(
          begin: 0.0,
          end: mod,
        ).animate(CurvedAnimation(parent: animation, curve: config.animCurve)),
        child: smartFade(child),
      );

    // Horizontal slide
    case EzTransitionType.slideX:
      return SlideTransition(
        position: Tween<Offset>(
          begin: Offset((config.isLTR ? 1.0 : -1.0) * mod, 0.0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: config.animCurve)),
        child: smartFade(child),
      );

    // Vertical slide
    case EzTransitionType.slideY:
      return SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0.0, mod),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: config.animCurve)),
        child: smartFade(child),
      );

    // Zoom
    case EzTransitionType.zoom:
      return ScaleTransition(
        scale: Tween<double>(
          begin: reverse ? 2.0 : 0.0,
          end: 1.0,
        ).animate(CurvedAnimation(parent: animation, curve: config.animCurve)),
        child: smartFade(child),
      );

    // None
    case EzTransitionType.none:
      return smartFade(child);
  }
}

/// Relaxed reading time (in ms) for a US tween...
/// 100 words per minute
Duration ezReadingTime(EzProvider config, String passage) {
  if (passage.trim().isEmpty) return Duration.zero;

  final int words = cjkCodes.contains(config.locale.languageCode)
      ? passage.replaceAll(RegExp(r'\s+'), '').length
      : passage.split(RegExp(r'\s+')).where((String w) => w.isNotEmpty).length;

  return Duration(milliseconds: ((words / 100) * 60 * 1000).ceil());
}

/// CAW! Must call/check [ezRootIsMounted] first!
BuildContext get ezRootContext => ezRootNav.currentContext!;

/// Checks that [ezRootNav]s BuildContext is both not null and mounted
bool get ezRootIsMounted => (ezRootNav.currentContext != null) && ezRootNav.currentContext!.mounted;

/// [ezRootNav]s [NavigatorState]s overlay
OverlayState? get ezRootOverlay => ezRootNav.currentState?.overlay;

/// 'Smart' keyboard arrow
Widget ezVisIcon(EzProvider config, bool show) => EzIcon(
      config,
      show
          ? Icons.keyboard_arrow_down
          : config.isLefty
              ? Icons.keyboard_arrow_right
              : Icons.keyboard_arrow_left,
      semanticLabel: show ? config.ezL10n.gClose : config.ezL10n.gOpen,
    );

/// Location of the owner of [context]
Offset ezWya(BuildContext context) =>
    (context.findRenderObject() as RenderBox).localToGlobal(Offset.zero);

/// Returns the longest [String] in [list]
String getLongest(List<String> list) =>
    list.reduce((String a, String b) => a.length > b.length ? a : b);

/// Returns whether an app was installed from the Google Play Store
/// Theoretically works on all platforms, but only relevant for Android
Future<bool> isGPlayInstall() async {
  final PackageInfo info = await PackageInfo.fromPlatform();
  return info.installerStore == 'com.android.vending';
}

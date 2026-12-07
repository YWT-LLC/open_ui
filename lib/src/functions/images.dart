/* open_ui
 * Copyright (c) 2022 YWT (Empathetech LLC). All rights reserved.
 * See LICENSE for distribution and usage details.
 */

import '../../open_ui.dart';

import 'dart:io';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

/// Returns and [AssetImage], [NetworkImage], or [FileImage] based on the [path]
ImageProvider ezImageProvider(String path, {double? scale}) {
  if (EzManager.isPathAsset(path)) {
    return AssetImage(path);
  } else if (ezUrlCheck(path)) {
    return NetworkImage(path, scale: scale ?? 1.0);
  } else {
    return FileImage(File(path), scale: scale ?? 1.0);
  }
}

/// Wraps an [ImagePicker] in a try/catch
/// Provide [prefsPath] to auto save successful results to [config]
Future<String?> ezImagePicker(
  // Local
  EzProvider config, {
  required BuildContext context,
  required ImageSource source,

  // Image picker
  String? prefsPath,
  double? maxWidth,
  double? maxHeight,
  int? imageQuality,
  CameraDevice preferredCameraDevice = CameraDevice.rear,
  bool requestFullMetadata = true,
}) async {
  try {
    final XFile? picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
      preferredCameraDevice: preferredCameraDevice,
      requestFullMetadata: requestFullMetadata,
    );
    if (picked == null) return null;

    if (prefsPath != null) await EzManager.setString(prefsPath, picked.path);
    return picked.path;
  } on Exception catch (e) {
    final String errorMsg = '${config.ezL10n.dsImgSetFailed}\n${e.toString()}';
    (context.mounted) ? ezLogAlert(config, context: context, message: errorMsg) : ezLog(errorMsg);
    return null;
  }
}

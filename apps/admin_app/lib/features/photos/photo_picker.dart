import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Maximum single photo upload size accepted by the API (`8 MB`).
const int maxPhotoUploadBytes = 8 * 1024 * 1024;

/// Where the staff member selects a photo from.
enum PhotoPickSource { camera, library }

/// One photo chosen from the camera or library, ready for immediate upload.
@immutable
class PickedPhoto {
  const PickedPhoto({
    required this.name,
    required this.bytes,
    this.localTempPath,
  });

  final String name;
  final Uint8List bytes;

  /// Temporary file path written by the platform image picker, deleted after upload or removal.
  final String? localTempPath;
}

/// Injectable photo picker interface so widget tests never invoke platform camera channels.
abstract interface class PhotoPicker {
  Future<List<PickedPhoto>> pick({
    required PhotoPickSource source,
    required int limit,
  });
}

/// Production [PhotoPicker] backed by `package:image_picker`.
class DevicePhotoPicker implements PhotoPicker {
  DevicePhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const double _maxSide = 2000;
  static const int _jpegQuality = 85;

  @override
  Future<List<PickedPhoto>> pick({
    required PhotoPickSource source,
    required int limit,
  }) async {
    if (limit < 1) return const <PickedPhoto>[];

    final List<XFile> files;
    switch (source) {
      case PhotoPickSource.camera:
        final shot = await _picker.pickImage(
          source: ImageSource.camera,
          maxWidth: _maxSide,
          maxHeight: _maxSide,
          imageQuality: _jpegQuality,
          requestFullMetadata: false,
        );
        files = shot == null ? const <XFile>[] : <XFile>[shot];
      case PhotoPickSource.library:
        if (limit == 1) {
          final single = await _picker.pickImage(
            source: ImageSource.gallery,
            maxWidth: _maxSide,
            maxHeight: _maxSide,
            imageQuality: _jpegQuality,
            requestFullMetadata: false,
          );
          files = single == null ? const <XFile>[] : <XFile>[single];
        } else {
          files = await _picker.pickMultiImage(
            maxWidth: _maxSide,
            maxHeight: _maxSide,
            imageQuality: _jpegQuality,
            limit: limit,
            requestFullMetadata: false,
          );
        }
    }

    if (files.isEmpty) return const <PickedPhoto>[];

    final picked = <PickedPhoto>[];
    for (final xfile in files) {
      final bytes = await xfile.readAsBytes();
      final rawName = xfile.name.trim();
      final rawPath = xfile.path.trim();
      picked.add(
        PickedPhoto(
          name: rawName.isEmpty ? 'photo.jpg' : rawName,
          bytes: bytes,
          localTempPath: rawPath.isEmpty ? null : rawPath,
        ),
      );
    }
    return picked;
  }
}

/// Safely removes a temporary photo file without following symlinks or logging paths.
Future<void> deleteTempPhotoFile(String? path) async {
  final trimmed = path?.trim();
  if (trimmed == null || trimmed.isEmpty) return;
  try {
    final kind = FileSystemEntity.typeSync(trimmed, followLinks: false);
    if (kind == FileSystemEntityType.file) {
      File(trimmed).deleteSync();
    }
  } on Object {
    // Ignore already-deleted or inaccessible temp files; never log paths or photo details.
  }
}

/// Injectable [PhotoPicker] provider overridden in tests.
final photoPickerProvider = Provider<PhotoPicker>((_) => DevicePhotoPicker());

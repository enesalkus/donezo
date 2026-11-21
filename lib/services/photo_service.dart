import 'dart:io';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Service encapsulating native camera capture and permanent local storage
/// of reassuring photo evidence files.
/// Keeps all camera and filesystem I/O isolated from providers and UI widgets.
class PhotoService {
  PhotoService._internal({
    ImagePicker? imagePicker,
    Future<Directory> Function()? documentsDirectoryProvider,
  })  : _imagePicker = imagePicker ?? ImagePicker(),
        _documentsDirectoryProvider =
            documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  static final PhotoService instance = PhotoService._internal();

  factory PhotoService({
    ImagePicker? imagePicker,
    Future<Directory> Function()? documentsDirectoryProvider,
  }) {
    if (imagePicker == null && documentsDirectoryProvider == null) {
      return instance;
    }
    return PhotoService._internal(
      imagePicker: imagePicker,
      documentsDirectoryProvider: documentsDirectoryProvider,
    );
  }

  static const String _evidenceDirectoryName = 'evidence_photos';

  final ImagePicker _imagePicker;
  final Future<Directory> Function() _documentsDirectoryProvider;

  /// Opens the device camera, lets the user confirm the photo, and copies it
  /// into a permanent subdirectory under the app's documents directory.
  ///
  /// Returns the permanent saved file path, or `null` if the user cancels or
  /// camera capture is unavailable on the current platform.
  Future<String?> captureAndSavePhoto(String taskId) async {
    XFile? pickedFile;
    try {
      pickedFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    } on UnimplementedError {
      return null;
    } on UnsupportedError {
      return null;
    }

    if (pickedFile == null) {
      return null;
    }

    final docsDir = await _documentsDirectoryProvider();
    final evidenceDir = Directory(p.join(docsDir.path, _evidenceDirectoryName));
    if (!await evidenceDir.exists()) {
      await evidenceDir.create(recursive: true);
    }

    final sanitizedTaskId = taskId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final destinationPath =
        p.join(evidenceDir.path, '${sanitizedTaskId}_$timestamp.jpg');

    final sourceFile = File(pickedFile.path);
    if (await sourceFile.exists()) {
      final copiedFile = await sourceFile.copy(destinationPath);
      return copiedFile.path;
    }

    await pickedFile.saveTo(destinationPath);
    return destinationPath;
  }

  /// Safely deletes a locally saved photo evidence file if it exists.
  Future<void> deletePhotoFile(String? path) async {
    if (path == null || path.trim().isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Ignore filesystem errors if the file was already removed externally.
    }
  }
}

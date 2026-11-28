import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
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
        _hasCustomDirectoryProvider = documentsDirectoryProvider != null,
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

  /// Automatic retention window for local photo evidence files (48 hours).
  static const Duration photoRetentionDuration = Duration(hours: 48);

  final ImagePicker _imagePicker;
  final bool _hasCustomDirectoryProvider;
  final Future<Directory> Function() _documentsDirectoryProvider;

  bool get _isFlutterTestEnvironment =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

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

  /// Resolves the `evidence_photos/` directory (or returns [directoryOverride]
  /// when provided for unit tests). Returns `null` if unavailable on the platform
  /// or during `flutter test` runs without a custom directory provider/override
  /// (avoiding real OS subprocess calls like `xdg-user-dir` inside `FakeAsync`).
  Future<Directory?> _resolveEvidenceDirectory({
    Directory? directoryOverride,
  }) async {
    if (directoryOverride != null) {
      return directoryOverride;
    }
    if (_isFlutterTestEnvironment && !_hasCustomDirectoryProvider) {
      return null;
    }
    try {
      final docsDir = await _documentsDirectoryProvider();
      return Directory(p.join(docsDir.path, _evidenceDirectoryName));
    } catch (_) {
      return null;
    }
  }

  /// Returns `true` if the photo file at [path] does not exist or its last
  /// modified age is greater than or equal to [maxAge].
  Future<bool> isPhotoExpired(
    String path, {
    DateTime? now,
    Duration maxAge = photoRetentionDuration,
  }) async {
    if (path.trim().isEmpty) return true;
    try {
      final file = File(path);
      if (!file.existsSync()) {
        return true;
      }
      final effectiveNow = now ?? DateTime.now();
      final lastModified = file.lastModifiedSync();
      return effectiveNow.difference(lastModified) >= maxAge;
    } on FileSystemException {
      return true;
    }
  }

  /// Scans `evidence_photos/` (or [directoryOverride]) and safely deletes all
  /// photo files whose age is `>= maxAge`. Returns the set of deleted paths.
  Future<Set<String>> deleteExpiredPhotos({
    DateTime? now,
    Duration maxAge = photoRetentionDuration,
    Directory? directoryOverride,
  }) async {
    final deletedPaths = <String>{};
    final evidenceDir = await _resolveEvidenceDirectory(
      directoryOverride: directoryOverride,
    );
    if (evidenceDir == null || !evidenceDir.existsSync()) {
      return deletedPaths;
    }

    final effectiveNow = now ?? DateTime.now();

    try {
      final entities = evidenceDir.listSync(followLinks: false);
      for (final entity in entities) {
        if (entity is! File) continue;
        try {
          final lastModified = entity.lastModifiedSync();
          if (effectiveNow.difference(lastModified) >= maxAge) {
            entity.deleteSync();
            deletedPaths.add(entity.path);
          }
        } on FileSystemException {
          // Ignore individual locked or already-removed files safely.
        }
      }
    } on FileSystemException {
      // Ignore directory read errors gracefully.
    }

    return deletedPaths;
  }
}

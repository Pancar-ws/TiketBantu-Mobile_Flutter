import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

typedef AppDirectoryProvider = Future<Directory> Function();

/// Handles validation and local persistence of optional ticket photo attachments
/// inside `{ApplicationDocumentsDirectory}/ticket_photos/{ticketId}.jpg`.
class FileHelper {
  FileHelper({AppDirectoryProvider? directoryProvider})
      : _directoryProvider =
            directoryProvider ?? getApplicationDocumentsDirectory;

  final AppDirectoryProvider _directoryProvider;

  static const int maxPhotoBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png'};
  static const String photoFolderName = 'ticket_photos';

  /// Validates file extension (JPG/PNG) and size (<= 5 MB).
  /// Throws [ArgumentError] with a Bahasa Indonesia message if invalid.
  static Future<int> validatePhotoFile(File file) async {
    if (!file.existsSync()) {
      throw ArgumentError('File foto tidak ditemukan.');
    }

    final byteLength = file.lengthSync();
    validatePhotoMetadata(path: file.path, byteLength: byteLength);
    return byteLength;
  }

  /// Synchronous metadata validation for extension and file size.
  static void validatePhotoMetadata({
    required String path,
    required int byteLength,
  }) {
    final ext = p.extension(path).toLowerCase().replaceFirst('.', '');
    if (!allowedExtensions.contains(ext)) {
      throw ArgumentError('Format foto harus JPG atau PNG.');
    }
    if (byteLength <= 0) {
      throw ArgumentError('File foto kosong atau rusak.');
    }
    if (byteLength > maxPhotoBytes) {
      throw ArgumentError('Ukuran foto melebihi batas maksimal 5 MB.');
    }
  }

  /// Validates and copies [sourceFile] into the app's private `ticket_photos/`
  /// folder as `{ticketId}.jpg`, returning the persisted file path.
  Future<String> saveTicketPhoto({
    required File sourceFile,
    required int ticketId,
  }) async {
    if (ticketId <= 0) {
      throw ArgumentError('ID aduan tidak valid untuk menyimpan foto.');
    }
    await validatePhotoFile(sourceFile);

    final baseDir = await _directoryProvider();
    final photosDir = Directory(p.join(baseDir.path, photoFolderName));
    if (!photosDir.existsSync()) {
      photosDir.createSync(recursive: true);
    }

    final destinationPath = p.join(photosDir.path, '$ticketId.jpg');
    final normalizedSource = p.normalize(sourceFile.path);
    final normalizedDest = p.normalize(destinationPath);

    if (normalizedSource == normalizedDest) {
      return destinationPath;
    }

    final destinationFile = File(destinationPath);
    if (destinationFile.existsSync()) {
      destinationFile.deleteSync();
    }
    final copied = sourceFile.copySync(destinationPath);
    return copied.path;
  }

  /// Safely deletes a local ticket photo if it exists.
  Future<void> deleteTicketPhoto(String? filePath) async {
    if (filePath == null || filePath.trim().isEmpty) return;
    try {
      final file = File(filePath);
      if (file.existsSync()) {
        file.deleteSync();
      }
    } catch (_) {
      // Ignore cleanup failures for missing or inaccessible files.
    }
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

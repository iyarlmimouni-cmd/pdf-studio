import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pdf_document_item.dart';

/// Manages local storage, favorites, renaming, importing, and deletion of PDF files.
class PdfStorageService {
  PdfStorageService({Future<Directory> Function()? baseDirectoryProvider})
    : _baseDirectoryProvider =
          baseDirectoryProvider ?? getApplicationDocumentsDirectory;

  static const _favoritesKey = 'pdf_studio_favorites';
  static const _seededKey = 'pdf_studio_seeded_welcome';
  static const _libraryFolderName = 'pdf_studio_library';

  final Future<Directory> Function() _baseDirectoryProvider;

  Future<Directory> getLibraryDirectory() async {
    final base = await _baseDirectoryProvider();
    final dir = Directory(p.join(base.path, _libraryFolderName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Set<String>> _getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_favoritesKey) ?? const <String>[]).toSet();
  }

  Future<void> _saveFavorites(Set<String> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, favorites.toList());
  }

  Future<bool> hasSeededWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_seededKey) ?? false;
  }

  Future<void> markSeededWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seededKey, true);
  }

  Future<List<PdfDocumentItem>> listDocuments() async {
    final dir = await getLibraryDirectory();
    final favorites = await _getFavorites();
    final items = <PdfDocumentItem>[];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.pdf')) {
        final stat = await entity.stat();
        final name = p.basename(entity.path);
        items.add(
          PdfDocumentItem(
            name: name,
            path: entity.path,
            sizeBytes: stat.size,
            modifiedAt: stat.modified,
            isFavorite: favorites.contains(entity.path),
          ),
        );
      }
    }

    items.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return items;
  }

  String _sanitizeFileName(String rawName) {
    var cleaned = rawName.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    if (cleaned.isEmpty) {
      cleaned = 'مستند_${DateTime.now().millisecondsSinceEpoch}';
    }
    if (!cleaned.toLowerCase().endsWith('.pdf')) {
      cleaned = '$cleaned.pdf';
    }
    return cleaned;
  }

  Future<String> _resolveUniquePath(Directory dir, String fileName) async {
    final sanitized = _sanitizeFileName(fileName);
    final baseName = sanitized.substring(0, sanitized.length - 4);
    var candidate = p.join(dir.path, sanitized);
    var counter = 1;
    while (await File(candidate).exists()) {
      candidate = p.join(dir.path, '${baseName}_$counter.pdf');
      counter++;
    }
    return candidate;
  }

  /// Saves raw PDF [bytes] to the library with a unique safe filename.
  Future<PdfDocumentItem> savePdfBytes(
    Uint8List bytes,
    String desiredName,
  ) async {
    final dir = await getLibraryDirectory();
    final targetPath = await _resolveUniquePath(dir, desiredName);
    final file = File(targetPath);
    await file.writeAsBytes(bytes, flush: true);
    final stat = await file.stat();
    return PdfDocumentItem(
      name: p.basename(targetPath),
      path: targetPath,
      sizeBytes: stat.size,
      modifiedAt: stat.modified,
    );
  }

  /// Copies an external PDF file into the app library.
  Future<PdfDocumentItem> importPdfFile(
    String sourcePath, {
    String? preferredName,
  }) async {
    final source = File(sourcePath);
    final bytes = await source.readAsBytes();
    final name = preferredName ?? p.basename(sourcePath);
    return savePdfBytes(bytes, name);
  }

  /// Saves an exported PNG image into a dedicated exports folder and returns the file.
  Future<File> saveExportedImage(Uint8List pngBytes, String fileName) async {
    final base = await _baseDirectoryProvider();
    final dir = Directory(p.join(base.path, 'pdf_studio_exports'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final safeName = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final file = File(p.join(dir.path, safeName));
    await file.writeAsBytes(pngBytes, flush: true);
    return file;
  }

  Future<PdfDocumentItem> renameDocument(
    PdfDocumentItem doc,
    String newName,
  ) async {
    final dir = await getLibraryDirectory();
    final newPath = await _resolveUniquePath(dir, newName);
    final oldFile = File(doc.path);
    final renamed = await oldFile.rename(newPath);

    final favorites = await _getFavorites();
    if (favorites.remove(doc.path)) {
      favorites.add(renamed.path);
      await _saveFavorites(favorites);
    }

    final stat = await renamed.stat();
    return PdfDocumentItem(
      name: p.basename(renamed.path),
      path: renamed.path,
      sizeBytes: stat.size,
      modifiedAt: stat.modified,
      isFavorite: favorites.contains(renamed.path),
    );
  }

  Future<PdfDocumentItem> duplicateDocument(PdfDocumentItem doc) async {
    final bytes = await File(doc.path).readAsBytes();
    return savePdfBytes(bytes, '${doc.displayName}_نسخة');
  }

  Future<void> deleteDocument(PdfDocumentItem doc) async {
    final file = File(doc.path);
    if (await file.exists()) {
      await file.delete();
    }
    final favorites = await _getFavorites();
    if (favorites.remove(doc.path)) {
      await _saveFavorites(favorites);
    }
  }

  Future<bool> toggleFavorite(PdfDocumentItem doc) async {
    final favorites = await _getFavorites();
    final isNowFavorite = !favorites.contains(doc.path);
    if (isNowFavorite) {
      favorites.add(doc.path);
    } else {
      favorites.remove(doc.path);
    }
    await _saveFavorites(favorites);
    return isNowFavorite;
  }

  Future<int> getTotalStorageBytes() async {
    final docs = await listDocuments();
    return docs.fold<int>(0, (sum, d) => sum + d.sizeBytes);
  }
}

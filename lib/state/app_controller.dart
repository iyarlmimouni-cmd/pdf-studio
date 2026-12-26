import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pdf_document_item.dart';
import '../models/pdf_options.dart';
import '../services/pdf_engine_service.dart';
import '../services/pdf_storage_service.dart';

enum LibrarySortOrder {
  newest('الأحدث'),
  name('الاسم'),
  size('الحجم');

  const LibrarySortOrder(this.label);
  final String label;
}

class AppController extends ChangeNotifier {
  AppController({
    PdfEngineService? engine,
    PdfStorageService? storage,
  }) : engine = engine ?? PdfEngineService(),
       storage = storage ?? PdfStorageService();

  static const _themeModeKey = 'pdf_studio_theme_mode';
  static const _paperSizeKey = 'pdf_studio_paper_size';

  final PdfEngineService engine;
  final PdfStorageService storage;

  List<PdfDocumentItem> _documents = const [];
  bool _isLoading = false;
  String _searchQuery = '';
  bool _favoritesOnly = false;
  LibrarySortOrder _sortOrder = LibrarySortOrder.newest;
  ThemeMode _themeMode = ThemeMode.system;
  PdfPaperSize _defaultPaperSize = PdfPaperSize.a4;

  List<PdfDocumentItem> get allDocuments => _documents;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  bool get favoritesOnly => _favoritesOnly;
  LibrarySortOrder get sortOrder => _sortOrder;
  ThemeMode get themeMode => _themeMode;
  PdfPaperSize get defaultPaperSize => _defaultPaperSize;

  int get totalStorageBytes =>
      _documents.fold<int>(0, (sum, doc) => sum + doc.sizeBytes);

  List<PdfDocumentItem> get filteredDocuments {
    var list = _documents.where((doc) {
      if (_favoritesOnly && !doc.isFavorite) return false;
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return doc.name.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    switch (_sortOrder) {
      case LibrarySortOrder.newest:
        list.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
      case LibrarySortOrder.name:
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case LibrarySortOrder.size:
        list.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
    }
    return list;
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_themeModeKey);
      _themeMode = switch (savedTheme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      final savedPaper = prefs.getString(_paperSizeKey);
      _defaultPaperSize = PdfPaperSize.values.firstWhere(
        (e) => e.name == savedPaper,
        orElse: () => PdfPaperSize.a4,
      );

      final alreadySeeded = await storage.hasSeededWelcome();
      final existing = await storage.listDocuments();
      if (!alreadySeeded && existing.isEmpty) {
        try {
          final welcomeBytes = await engine.createWelcomeGuidePdf();
          await storage.savePdfBytes(welcomeBytes, 'دليل_ستوديو_PDF.pdf');
          await storage.markSeededWelcome();
        } catch (_) {
          // Ignore seeding failure if running in restricted test harness.
        }
      }

      _documents = await storage.listDocuments();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshDocuments() async {
    _documents = await storage.listDocuments();
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void toggleFavoritesOnly() {
    _favoritesOnly = !_favoritesOnly;
    notifyListeners();
  }

  void setSortOrder(LibrarySortOrder order) {
    _sortOrder = order;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_themeModeKey, value);
  }

  Future<void> setDefaultPaperSize(PdfPaperSize size) async {
    _defaultPaperSize = size;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_paperSizeKey, size.name);
  }

  Future<PdfDocumentItem> savePdf(Uint8List bytes, String fileName) async {
    final item = await storage.savePdfBytes(bytes, fileName);
    await refreshDocuments();
    return item;
  }

  Future<PdfDocumentItem> importPdfFromPath(
    String sourcePath, {
    String? preferredName,
  }) async {
    final item = await storage.importPdfFile(
      sourcePath,
      preferredName: preferredName,
    );
    await refreshDocuments();
    return item;
  }

  Future<void> toggleFavorite(PdfDocumentItem doc) async {
    await storage.toggleFavorite(doc);
    await refreshDocuments();
  }

  Future<void> renameDocument(PdfDocumentItem doc, String newName) async {
    await storage.renameDocument(doc, newName);
    await refreshDocuments();
  }

  Future<void> duplicateDocument(PdfDocumentItem doc) async {
    await storage.duplicateDocument(doc);
    await refreshDocuments();
  }

  Future<void> deleteDocument(PdfDocumentItem doc) async {
    await storage.deleteDocument(doc);
    await refreshDocuments();
  }

  Future<PdfDocumentItem> createSampleGuide() async {
    final bytes = await engine.createWelcomeGuidePdf();
    return savePdf(bytes, 'دليل_ستوديو_PDF.pdf');
  }
}

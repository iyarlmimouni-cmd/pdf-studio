import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf_studio/main.dart';
import 'package:pdf_studio/models/pdf_options.dart';
import 'package:pdf_studio/services/pdf_engine_service.dart';
import 'package:pdf_studio/services/pdf_storage_service.dart';
import 'package:pdf_studio/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Valid 4x4 RGBA PNG bytes for deterministic offline testing.
final Uint8List _samplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAYAAACp8Z5+AAAAEklEQVR4nGP4z8DwHxkzkC4AADxAH+HggXe0AAAAAElFTkSuQmCC',
);

Future<pw.Font> _diskFontLoader(String assetPath) async {
  final file = File(assetPath);
  final bytes = await file.readAsBytes();
  return pw.Font.ttf(ByteData.sublistView(bytes));
}

Future<List<RenderedPdfPage>> _mockRasterizer(
  Uint8List pdfBytes, {
  List<int>? pages,
  double dpi = 144,
}) async {
  final count = pages?.length ?? 2;
  return List.generate(
    count,
    (_) => RenderedPdfPage(pngBytes: _samplePngBytes, width: 595, height: 842),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PageRangeParser', () {
    test('parses single pages, ranges, and Arabic numerals', () {
      expect(PageRangeParser.parse('1-3, 5', 6), [0, 1, 2, 4]);
      expect(PageRangeParser.parse('٢-٤، ٦', 6), [1, 2, 3, 5]);
      expect(PageRangeParser.parse('3-1', 5), [0, 1, 2]);
    });

    test('throws on out-of-bounds page numbers', () {
      expect(
        () => PageRangeParser.parse('1-10', 4),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('PdfEngineService', () {
    late PdfEngineService engine;

    setUp(() {
      engine = PdfEngineService(
        rasterizer: _mockRasterizer,
        fontLoader: _diskFontLoader,
      );
    });

    test('creates valid Arabic RTL PDF document with invoice table', () async {
      final bytes = await engine.createDocumentFromText(
        title: 'فاتورة تجريبية',
        subtitle: 'عميل تجريبي',
        author: 'ستوديو PDF',
        body: '# تفاصيل\n- خدمة برمجة\nملاحظة عامة',
        invoiceItems: const [
          InvoiceLineItem(description: 'تصميم', quantity: 2, unitPrice: 150),
        ],
      );

      expect(bytes.length, greaterThan(1000));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });

    test('creates PDF from images', () async {
      final bytes = await engine.createPdfFromImages(
        imagesBytes: [_samplePngBytes, _samplePngBytes],
      );
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });

    test('merges, extracts, watermarks, and signs PDFs', () async {
      final samplePdf = await engine.createWelcomeGuidePdf();

      final merged = await engine.mergePdfs([samplePdf, samplePdf]);
      expect(String.fromCharCodes(merged.take(4)), '%PDF');

      final extracted = await engine.extractPages(samplePdf, [0]);
      expect(String.fromCharCodes(extracted.take(4)), '%PDF');

      final watermarked = await engine.addWatermark(
        samplePdf,
        watermarkText: 'سري',
      );
      expect(String.fromCharCodes(watermarked.take(4)), '%PDF');

      final signed = await engine.addSignature(
        samplePdf,
        signaturePngBytes: _samplePngBytes,
        targetPageIndex: 0,
      );
      expect(String.fromCharCodes(signed.take(4)), '%PDF');
    });
  });

  group('PdfStorageService & Widget smoke test', () {
    late Directory tempDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = await Directory.systemTemp.createTemp('pdf_studio_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('saves, lists, favorites, renames, duplicates, and deletes PDFs', () async {
      final storage = PdfStorageService(
        baseDirectoryProvider: () async => tempDir,
      );
      final engine = PdfEngineService(
        rasterizer: _mockRasterizer,
        fontLoader: _diskFontLoader,
      );

      final bytes = await engine.createWelcomeGuidePdf();
      final saved = await storage.savePdfBytes(bytes, 'تقرير_أول');
      expect(saved.name, 'تقرير_أول.pdf');

      final isFav = await storage.toggleFavorite(saved);
      expect(isFav, isTrue);

      final renamed = await storage.renameDocument(saved, 'تقرير_معدل');
      expect(renamed.name, 'تقرير_معدل.pdf');
      expect(renamed.isFavorite, isTrue);

      final copy = await storage.duplicateDocument(renamed);
      expect(copy.name, contains('نسخة'));

      final docs = await storage.listDocuments();
      expect(docs.length, 2);

      await storage.deleteDocument(copy);
      expect((await storage.listDocuments()).length, 1);
    });

    testWidgets('renders Arabic RTL navigation shell and switches tabs', (
      tester,
    ) async {
      final storage = PdfStorageService(
        baseDirectoryProvider: () async => tempDir,
      );
      final engine = PdfEngineService(
        rasterizer: _mockRasterizer,
        fontLoader: _diskFontLoader,
      );
      final controller = AppController(engine: engine, storage: storage);
      await tester.runAsync(() => controller.initialize());

      await tester.pumpWidget(
        PdfStudioApp(controller: controller, autoInitialize: false),
      );
      await tester.pumpAndSettle();

      expect(find.text('ستوديو PDF'), findsOneWidget);
      expect(find.text('المكتبة'), findsOneWidget);
      expect(find.text('الأدوات'), findsOneWidget);
      expect(find.text('إنشاء'), findsOneWidget);
      expect(find.text('الإعدادات'), findsOneWidget);

      await tester.tap(find.text('الأدوات'));
      await tester.pumpAndSettle();
      expect(find.text('دمج ملفات PDF'), findsOneWidget);
      expect(find.text('توقيع PDF'), findsOneWidget);

      await tester.tap(find.text('الإعدادات'));
      await tester.pumpAndSettle();
      expect(find.text('المظهر والسمة'), findsOneWidget);
    });
  });
}

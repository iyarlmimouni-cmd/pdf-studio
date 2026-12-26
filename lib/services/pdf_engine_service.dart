import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/pdf_options.dart';

/// Represents a rasterized PDF page image with its dimensions.
class RenderedPdfPage {
  const RenderedPdfPage({
    required this.pngBytes,
    required this.width,
    required this.height,
  });

  final Uint8List pngBytes;
  final int width;
  final int height;
}

typedef PdfPageRasterizer =
    Future<List<RenderedPdfPage>> Function(
      Uint8List pdfBytes, {
      List<int>? pages,
      double dpi,
    });

typedef FontLoader = Future<pw.Font> Function(String assetPath);

/// Core PDF creation, rasterization, merging, splitting, signing, and watermarking engine.
class PdfEngineService {
  PdfEngineService({PdfPageRasterizer? rasterizer, FontLoader? fontLoader})
    : _rasterizer = rasterizer ?? _defaultRasterizer,
      _fontLoader = fontLoader ?? _defaultFontLoader;

  final PdfPageRasterizer _rasterizer;
  final FontLoader _fontLoader;

  pw.Font? _regularFont;
  pw.Font? _boldFont;

  static Future<pw.Font> _defaultFontLoader(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    return pw.Font.ttf(data);
  }

  static Future<List<RenderedPdfPage>> _defaultRasterizer(
    Uint8List pdfBytes, {
    List<int>? pages,
    double dpi = 144,
  }) async {
    final rendered = <RenderedPdfPage>[];
    await for (final page in Printing.raster(pdfBytes, pages: pages, dpi: dpi)) {
      final png = await page.toPng();
      rendered.add(
        RenderedPdfPage(pngBytes: png, width: page.width, height: page.height),
      );
    }
    return rendered;
  }

  Future<pw.ThemeData> _loadTheme() async {
    _regularFont ??= await _fontLoader('assets/fonts/DejaVuSans.ttf');
    _boldFont ??= await _fontLoader('assets/fonts/DejaVuSans-Bold.ttf');
    return pw.ThemeData.withFont(base: _regularFont!, bold: _boldFont!);
  }

  /// Rasterizes pages of [pdfBytes] into PNG images for viewing or processing.
  Future<List<RenderedPdfPage>> rasterizePages(
    Uint8List pdfBytes, {
    List<int>? pages,
    double dpi = 144,
  }) {
    return _rasterizer(pdfBytes, pages: pages, dpi: dpi);
  }

  /// Creates a rich Arabic RTL or English LTR PDF document from text and optional invoice items.
  Future<Uint8List> createDocumentFromText({
    required String title,
    required String body,
    String subtitle = '',
    String author = '',
    PdfPaperSize paperSize = PdfPaperSize.a4,
    bool isRtl = true,
    double fontSize = 13,
    bool showPageNumbers = true,
    bool showHeader = true,
    PdfColor accentColor = const PdfColor.fromInt(0xFF1E3A8A),
    List<InvoiceLineItem> invoiceItems = const [],
    String currencyLabel = 'ر.س',
  }) async {
    final theme = await _loadTheme();
    final doc = pw.Document(
      title: title.trim().isEmpty ? 'مستند PDF' : title.trim(),
      author: author.trim(),
      creator: 'ستوديو PDF',
    );

    final textDir = isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    final align = isRtl ? pw.TextAlign.right : pw.TextAlign.left;
    final dateStr = DateFormat('yyyy/MM/dd').format(DateTime.now());
    final paragraphs = body
        .split('\n')
        .map((line) => line.trimRight())
        .toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: paperSize.format,
        margin: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 36),
        theme: theme,
        textDirection: textDir,
        header: showHeader
            ? (context) => pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 16),
                padding: const pw.EdgeInsets.only(bottom: 8),
                decoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: accentColor, width: 1.5),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      title.trim().isEmpty ? 'مستند جديد' : title.trim(),
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                    pw.Text(
                      dateStr,
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ),
              )
            : null,
        footer: showPageNumbers
            ? (context) => pw.Container(
                margin: const pw.EdgeInsets.only(top: 12),
                padding: const pw.EdgeInsets.only(top: 6),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    top: pw.BorderSide(color: PdfColors.grey300, width: 0.8),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      author.trim().isEmpty ? 'ستوديو PDF' : author.trim(),
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      isRtl
                          ? 'صفحة ${context.pageNumber} من ${context.pagesCount}'
                          : 'Page ${context.pageNumber} of ${context.pagesCount}',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              )
            : null,
        build: (context) {
          final widgets = <pw.Widget>[
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColor(
                  accentColor.red,
                  accentColor.green,
                  accentColor.blue,
                  0.08,
                ),
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(
                  color: PdfColor(
                    accentColor.red,
                    accentColor.green,
                    accentColor.blue,
                    0.25,
                  ),
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: isRtl
                    ? pw.CrossAxisAlignment.end
                    : pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    title.trim().isEmpty ? 'مستند بدون عنوان' : title.trim(),
                    textAlign: align,
                    style: pw.TextStyle(
                      fontSize: fontSize + 7,
                      fontWeight: pw.FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                  if (subtitle.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 6),
                    pw.Text(
                      subtitle.trim(),
                      textAlign: align,
                      style: pw.TextStyle(
                        fontSize: fontSize - 1,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                  if (author.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      isRtl
                          ? 'إعداد: ${author.trim()}  •  $dateStr'
                          : 'By: ${author.trim()}  •  $dateStr',
                      textAlign: align,
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            pw.SizedBox(height: 18),
          ];

          for (final line in paragraphs) {
            if (line.trim().isEmpty) {
              widgets.add(pw.SizedBox(height: 8));
            } else if (line.startsWith('# ')) {
              widgets.add(
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
                  child: pw.Text(
                    line.substring(2).trim(),
                    textAlign: align,
                    style: pw.TextStyle(
                      fontSize: fontSize + 3,
                      fontWeight: pw.FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ),
              );
            } else if (line.startsWith('- ') || line.startsWith('• ')) {
              final text = line.substring(2).trim();
              widgets.add(
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 5),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(
                        width: 6,
                        height: 6,
                        margin: const pw.EdgeInsets.only(top: 6, left: 8, right: 8),
                        decoration: pw.BoxDecoration(
                          color: accentColor,
                          shape: pw.BoxShape.circle,
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          text,
                          textAlign: align,
                          style: pw.TextStyle(fontSize: fontSize, lineSpacing: 4),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            } else {
              widgets.add(
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 6),
                  child: pw.Text(
                    line,
                    textAlign: align,
                    style: pw.TextStyle(fontSize: fontSize, lineSpacing: 4),
                  ),
                ),
              );
            }
          }

          if (invoiceItems.isNotEmpty) {
            final grandTotal = invoiceItems.fold<double>(
              0,
              (sum, item) => sum + item.total,
            );

            widgets.add(pw.SizedBox(height: 16));
            widgets.add(
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.7),
                columnWidths: const {
                  0: pw.FlexColumnWidth(2.4),
                  1: pw.FlexColumnWidth(1.0),
                  2: pw.FlexColumnWidth(1.3),
                  3: pw.FlexColumnWidth(1.4),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: accentColor),
                    children: [
                      _tableHeaderCell(isRtl ? 'البند / الوصف' : 'Description'),
                      _tableHeaderCell(isRtl ? 'الكمية' : 'Qty'),
                      _tableHeaderCell(isRtl ? 'سعر الوحدة' : 'Unit Price'),
                      _tableHeaderCell(isRtl ? 'الإجمالي' : 'Total'),
                    ],
                  ),
                  ...invoiceItems.map(
                    (item) => pw.TableRow(
                      children: [
                        _tableDataCell(item.description, align: align),
                        _tableDataCell(
                          '${item.quantity}',
                          align: pw.TextAlign.center,
                        ),
                        _tableDataCell(
                          '${item.unitPrice.toStringAsFixed(2)} $currencyLabel',
                          align: pw.TextAlign.center,
                        ),
                        _tableDataCell(
                          '${item.total.toStringAsFixed(2)} $currencyLabel',
                          align: pw.TextAlign.center,
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
            widgets.add(pw.SizedBox(height: 12));
            widgets.add(
              pw.Align(
                alignment: isRtl
                    ? pw.Alignment.centerLeft
                    : pw.Alignment.centerRight,
                child: pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: pw.BoxDecoration(
                    color: accentColor,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Text(
                    isRtl
                        ? 'الإجمالي الكلي: ${grandTotal.toStringAsFixed(2)} $currencyLabel'
                        : 'Grand Total: ${grandTotal.toStringAsFixed(2)} $currencyLabel',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: fontSize,
                    ),
                  ),
                ),
              ),
            );
          }

          return widgets;
        },
      ),
    );

    return doc.save();
  }

  pw.Widget _tableHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  pw.Widget _tableDataCell(
    String text, {
    pw.TextAlign align = pw.TextAlign.right,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  /// Generates a welcoming sample Arabic PDF so users can immediately try every tool.
  Future<Uint8List> createWelcomeGuidePdf() {
    return createDocumentFromText(
      title: 'مرحباً بك في ستوديو PDF',
      subtitle: 'دليل سريع لأهم الميزات والأدوات المتوفرة على هاتفك',
      author: 'ستوديو PDF',
      isRtl: true,
      body: '''
# نظرة عامة
تطبيق ستوديو PDF يمنحك كل ما تحتاجه لإنشاء وقراءة وتعديل وإدارة ملفات PDF بسهولة وسرعة مباشرة من هاتفك دون الحاجة لاتصال بالإنترنت.

# أبرز الميزات المتاحة
- قراءة ملفات PDF بوضوح مع التكبير والتصغير والتنقل السريع والوضع الليلي.
- إنشاء مستندات وفواتير وخطابات رسمية باللغة العربية والإنجليزية وتصديرها فوراً كـ PDF.
- تحويل الصور من المعرض أو الكاميرا إلى ملف PDF متعدد الصفحات مع إمكانية إعادة الترتيب.
- دمج عدة ملفات PDF في ملف واحد منظم.
- تقسيم واستخراج صفحات محددة من أي ملف PDF.
- رسم التوقيع اليدوي وإضافته مباشرة على أي صفحة في المستند.
- إضافة علامة مائية مخصصة لحماية مستنداتك.
- تصدير صفحات ملفات PDF كصور PNG عالية الجودة ومشاركتها أو طباعتها.

# نصيحة للبدء
يمكنك تجربة أدوات التوقيع والعلامة المائية والتقسيم مباشرة على هذا الملف النموذجي من القائمة السفلية أو شريط الأدوات العلوي داخل القارئ.
''',
    );
  }

  /// Creates a multi-page PDF from a list of image byte buffers.
  Future<Uint8List> createPdfFromImages({
    required List<Uint8List> imagesBytes,
    PdfPaperSize paperSize = PdfPaperSize.a4,
    double margin = 20,
    ImageFitOption fitOption = ImageFitOption.contain,
    String title = 'صور إلى PDF',
  }) async {
    if (imagesBytes.isEmpty) {
      throw ArgumentError('يجب اختيار صورة واحدة على الأقل');
    }

    final doc = pw.Document(title: title, creator: 'ستوديو PDF');
    final boxFit = switch (fitOption) {
      ImageFitOption.contain => pw.BoxFit.contain,
      ImageFitOption.cover => pw.BoxFit.cover,
      ImageFitOption.fitWidth => pw.BoxFit.fitWidth,
    };

    for (final bytes in imagesBytes) {
      final image = pw.MemoryImage(bytes);
      doc.addPage(
        pw.Page(
          pageFormat: paperSize.format,
          margin: pw.EdgeInsets.all(margin),
          build: (context) => pw.Center(
            child: pw.Image(image, fit: boxFit),
          ),
        ),
      );
    }

    return doc.save();
  }

  /// Merges multiple PDF files into one combined PDF.
  Future<Uint8List> mergePdfs(
    List<Uint8List> pdfFiles, {
    double dpi = 150,
    String title = 'ملف PDF مدمج',
  }) async {
    if (pdfFiles.length < 2) {
      throw ArgumentError('يجب اختيار ملفين على الأقل للدمج');
    }

    final doc = pw.Document(title: title, creator: 'ستوديو PDF');

    for (final pdfBytes in pdfFiles) {
      final pages = await _rasterizer(pdfBytes, dpi: dpi);
      for (final page in pages) {
        final format = _pageFormatFromPixels(page.width, page.height, dpi);
        final img = pw.MemoryImage(page.pngBytes);
        doc.addPage(
          pw.Page(
            pageFormat: format,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.FullPage(
              ignoreMargins: true,
              child: pw.Image(img, fit: pw.BoxFit.fill),
            ),
          ),
        );
      }
    }

    return doc.save();
  }

  /// Extracts specific 0-based page indices from [pdfBytes] into a new PDF.
  Future<Uint8List> extractPages(
    Uint8List pdfBytes,
    List<int> zeroBasedPageIndices, {
    double dpi = 150,
    String title = 'صفحات مستخرجة',
  }) async {
    if (zeroBasedPageIndices.isEmpty) {
      throw ArgumentError('يجب اختيار صفحة واحدة على الأقل');
    }

    final pages = await _rasterizer(
      pdfBytes,
      pages: zeroBasedPageIndices,
      dpi: dpi,
    );
    if (pages.isEmpty) {
      throw StateError('تعذر استخراج الصفحات المحددة من الملف');
    }

    final doc = pw.Document(title: title, creator: 'ستوديو PDF');
    for (final page in pages) {
      final format = _pageFormatFromPixels(page.width, page.height, dpi);
      final img = pw.MemoryImage(page.pngBytes);
      doc.addPage(
        pw.Page(
          pageFormat: format,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Image(img, fit: pw.BoxFit.fill),
          ),
        ),
      );
    }

    return doc.save();
  }

  /// Overlays a semi-transparent rotated watermark across every page of [pdfBytes].
  Future<Uint8List> addWatermark(
    Uint8List pdfBytes, {
    required String watermarkText,
    double opacity = 0.25,
    double angleDegrees = -35,
    double fontSize = 48,
    PdfColor color = PdfColors.red700,
    double dpi = 150,
  }) async {
    final trimmed = watermarkText.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('نص العلامة المائية مطلوب');
    }

    final theme = await _loadTheme();
    final pages = await _rasterizer(pdfBytes, dpi: dpi);
    if (pages.isEmpty) {
      throw StateError('الملف لا يحتوي على صفحات');
    }

    final doc = pw.Document(creator: 'ستوديو PDF');
    final radians = angleDegrees * math.pi / 180.0;
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(trimmed);

    for (final page in pages) {
      final format = _pageFormatFromPixels(page.width, page.height, dpi);
      final img = pw.MemoryImage(page.pngBytes);
      doc.addPage(
        pw.Page(
          pageFormat: format,
          margin: pw.EdgeInsets.zero,
          theme: theme,
          build: (_) => pw.Stack(
            alignment: pw.Alignment.center,
            children: [
              pw.Positioned.fill(child: pw.Image(img, fit: pw.BoxFit.fill)),
              pw.Opacity(
                opacity: opacity.clamp(0.05, 0.9),
                child: pw.Transform.rotate(
                  angle: radians,
                  child: pw.Directionality(
                    textDirection: hasArabic
                        ? pw.TextDirection.rtl
                        : pw.TextDirection.ltr,
                    child: pw.Text(
                      trimmed,
                      style: pw.TextStyle(
                        fontSize: fontSize,
                        fontWeight: pw.FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return doc.save();
  }

  /// Stamps a PNG signature onto [targetPageIndex] (0-based) of [pdfBytes].
  Future<Uint8List> addSignature(
    Uint8List pdfBytes, {
    required Uint8List signaturePngBytes,
    required int targetPageIndex,
    SignaturePlacement placement = SignaturePlacement.bottomRight,
    double widthFraction = 0.28,
    double dpi = 150,
  }) async {
    final pages = await _rasterizer(pdfBytes, dpi: dpi);
    if (pages.isEmpty) {
      throw StateError('الملف لا يحتوي على صفحات');
    }
    if (targetPageIndex < 0 || targetPageIndex >= pages.length) {
      throw RangeError.range(targetPageIndex, 0, pages.length - 1);
    }

    final doc = pw.Document(creator: 'ستوديو PDF');
    final sigImage = pw.MemoryImage(signaturePngBytes);

    final alignment = switch (placement) {
      SignaturePlacement.bottomRight => pw.Alignment.bottomRight,
      SignaturePlacement.bottomCenter => pw.Alignment.bottomCenter,
      SignaturePlacement.bottomLeft => pw.Alignment.bottomLeft,
      SignaturePlacement.topRight => pw.Alignment.topRight,
    };

    for (var i = 0; i < pages.length; i++) {
      final page = pages[i];
      final format = _pageFormatFromPixels(page.width, page.height, dpi);
      final img = pw.MemoryImage(page.pngBytes);

      doc.addPage(
        pw.Page(
          pageFormat: format,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Stack(
            children: [
              pw.Positioned.fill(child: pw.Image(img, fit: pw.BoxFit.fill)),
              if (i == targetPageIndex)
                pw.Positioned.fill(
                  child: pw.Padding(
                    padding: const pw.EdgeInsets.all(32),
                    child: pw.Align(
                      alignment: alignment,
                      child: pw.SizedBox(
                        width: format.width * widthFraction.clamp(0.15, 0.5),
                        child: pw.Image(sigImage, fit: pw.BoxFit.contain),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return doc.save();
  }

  PdfPageFormat _pageFormatFromPixels(int widthPx, int heightPx, double dpi) {
    if (widthPx <= 0 || heightPx <= 0 || dpi <= 0) {
      return PdfPageFormat.a4;
    }
    final widthPts = widthPx * PdfPageFormat.inch / dpi;
    final heightPts = heightPx * PdfPageFormat.inch / dpi;
    return PdfPageFormat(widthPts, heightPts);
  }
}

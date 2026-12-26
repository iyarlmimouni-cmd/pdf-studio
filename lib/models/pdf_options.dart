import 'package:pdf/pdf.dart';

enum PdfPaperSize {
  a4('A4', PdfPageFormat.a4),
  letter('Letter', PdfPageFormat.letter),
  a5('A5', PdfPageFormat.a5);

  const PdfPaperSize(this.label, this.format);

  final String label;
  final PdfPageFormat format;
}

enum DocumentTemplate {
  blank('مستند فارغ', 'ابدأ بكتابة مستندك الخاص بحرية كاملة'),
  report('تقرير احترافي', 'تقرير منظم بعنوان ومقدمة ونقاط رئيسية'),
  invoice('فاتورة بسيطة', 'فاتورة منظمة بجدول أصناف وإجمالي تلقائي'),
  letter('خطاب رسمي', 'رسالة رسمية منسقة مع التحية والتوقيع');

  const DocumentTemplate(this.title, this.subtitle);

  final String title;
  final String subtitle;
}

enum SignaturePlacement {
  bottomRight('أسفل اليمين'),
  bottomCenter('أسفل الوسط'),
  bottomLeft('أسفل اليسار'),
  topRight('أعلى اليمين');

  const SignaturePlacement(this.label);

  final String label;
}

enum ImageFitOption {
  contain('احتواء كامل'),
  cover('ملء الصفحة'),
  fitWidth('ملء العرض');

  const ImageFitOption(this.label);

  final String label;
}

class InvoiceLineItem {
  const InvoiceLineItem({
    required this.description,
    required this.quantity,
    required this.unitPrice,
  });

  final String description;
  final int quantity;
  final double unitPrice;

  double get total => quantity * unitPrice;
}

/// Parses page selection strings like "1-3, 5, 7-8" (including Arabic numerals)
/// into unique, sorted 0-based page indices validated against [totalPages].
class PageRangeParser {
  static String normalizeDigits(String input) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    const persianDigits = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final arIdx = arabicDigits.indexOf(char);
      if (arIdx != -1) {
        buffer.write(arIdx);
        continue;
      }
      final faIdx = persianDigits.indexOf(char);
      if (faIdx != -1) {
        buffer.write(faIdx);
        continue;
      }
      buffer.write(char);
    }
    return buffer.toString();
  }

  static List<int> parse(String rawInput, int totalPages) {
    if (totalPages <= 0) {
      return const [];
    }
    final normalized = normalizeDigits(rawInput)
        .replaceAll('،', ',')
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .trim();

    if (normalized.isEmpty) {
      return const [];
    }

    final selected = <int>{};
    final parts = normalized.split(',');

    for (final rawPart in parts) {
      final part = rawPart.trim();
      if (part.isEmpty) continue;

      if (part.contains('-')) {
        final bounds = part.split('-').map((s) => s.trim()).toList();
        if (bounds.length != 2) {
          throw FormatException('نطاق صفحات غير صالح: $part');
        }
        final start = int.tryParse(bounds[0]);
        final end = int.tryParse(bounds[1]);
        if (start == null || end == null || start < 1 || end < 1) {
          throw FormatException('أرقام صفحات غير صالحة: $part');
        }
        final low = start <= end ? start : end;
        final high = start <= end ? end : start;
        if (high > totalPages) {
          throw FormatException(
            'رقم الصفحة $high يتجاوز عدد صفحات الملف ($totalPages)',
          );
        }
        for (var p = low; p <= high; p++) {
          selected.add(p - 1);
        }
      } else {
        final page = int.tryParse(part);
        if (page == null || page < 1 || page > totalPages) {
          throw FormatException(
            'رقم صفحة غير صالح ($part). يجب أن يكون بين 1 و $totalPages',
          );
        }
        selected.add(page - 1);
      }
    }

    final result = selected.toList()..sort();
    return result;
  }
}

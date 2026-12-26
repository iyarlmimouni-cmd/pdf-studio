import 'package:intl/intl.dart';

/// Represents a PDF file managed inside the app's local library.
class PdfDocumentItem {
  const PdfDocumentItem({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.modifiedAt,
    this.isFavorite = false,
  });

  final String name;
  final String path;
  final int sizeBytes;
  final DateTime modifiedAt;
  final bool isFavorite;

  String get displayName {
    if (name.toLowerCase().endsWith('.pdf')) {
      return name.substring(0, name.length - 4);
    }
    return name;
  }

  String get formattedSize {
    if (sizeBytes < 1024) {
      return '$sizeBytes بايت';
    }
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} ك.ب';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} م.ب';
  }

  String get formattedDate {
    return DateFormat('yyyy/MM/dd - HH:mm').format(modifiedAt);
  }

  PdfDocumentItem copyWith({
    String? name,
    String? path,
    int? sizeBytes,
    DateTime? modifiedAt,
    bool? isFavorite,
  }) {
    return PdfDocumentItem(
      name: name ?? this.name,
      path: path ?? this.path,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

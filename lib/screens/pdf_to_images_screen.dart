import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../models/pdf_document_item.dart';
import '../services/pdf_engine_service.dart';
import '../state/app_controller.dart';
import '../widgets/pdf_picker_sheet.dart';

class PdfToImagesScreen extends StatefulWidget {
  const PdfToImagesScreen({
    super.key,
    required this.controller,
    this.initialDocument,
  });

  final AppController controller;
  final PdfDocumentItem? initialDocument;

  @override
  State<PdfToImagesScreen> createState() => _PdfToImagesScreenState();
}

class _PdfToImagesScreenState extends State<PdfToImagesScreen> {
  PdfDocumentItem? _doc;
  List<RenderedPdfPage> _pages = const [];
  double _dpi = 150;
  bool _loading = false;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialDocument != null) {
      _renderDocument(widget.initialDocument!);
    }
  }

  Future<void> _pickDocument() async {
    final doc = await showPdfPickerSheet(
      context,
      widget.controller,
      title: 'اختر ملف PDF لتصدير صفحاته كصور',
    );
    if (doc != null && mounted) {
      await _renderDocument(doc);
    }
  }

  Future<void> _renderDocument(PdfDocumentItem doc) async {
    setState(() {
      _doc = doc;
      _loading = true;
      _pages = const [];
    });
    try {
      final bytes = await File(doc.path).readAsBytes();
      final rendered = await widget.controller.engine.rasterizePages(
        bytes,
        dpi: _dpi,
      );
      if (!mounted) return;
      setState(() {
        _pages = rendered;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('فشل تحويل الصفحات: $e')));
    }
  }

  Future<void> _sharePages(List<int> indices) async {
    if (_doc == null || indices.isEmpty) return;
    setState(() => _exporting = true);
    try {
      final files = <XFile>[];
      for (final idx in indices) {
        final saved = await widget.controller.storage.saveExportedImage(
          _pages[idx].pngBytes,
          '${_doc!.displayName}_page_${idx + 1}.png',
        );
        files.add(XFile(saved.path));
      }
      await SharePlus.instance.share(
        ShareParams(
          files: files,
          text: 'صور مستخرجة من ${_doc!.displayName}',
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تحويل PDF إلى صور'),
        actions: [
          TextButton.icon(
            onPressed: _pickDocument,
            icon: const Icon(Icons.folder_open_rounded),
            label: Text(_doc == null ? 'اختيار ملف' : 'تغيير'),
          ),
        ],
      ),
      body: _doc == null
          ? Center(
              child: FilledButton.tonalIcon(
                onPressed: _pickDocument,
                icon: const Icon(Icons.photo_library_rounded),
                label: const Text('اختر ملف PDF للتحويل'),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      const Text('دقة الصور:'),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SegmentedButton<double>(
                          segments: const [
                            ButtonSegment(value: 120, label: Text('متوسطة')),
                            ButtonSegment(value: 150, label: Text('عالية')),
                            ButtonSegment(value: 220, label: Text('فائقة')),
                          ],
                          selected: {_dpi},
                          onSelectionChanged: (set) {
                            setState(() => _dpi = set.first);
                            if (_doc != null) {
                              _renderDocument(_doc!);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.72,
                              ),
                          itemCount: _pages.length,
                          itemBuilder: (_, idx) {
                            return Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Image.memory(
                                      _pages[idx].pngBytes,
                                      fit: BoxFit.contain,
                                      width: double.infinity,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'صفحة ${idx + 1}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.share_rounded,
                                            size: 20,
                                          ),
                                          tooltip: 'مشاركة الصورة',
                                          onPressed: _exporting
                                              ? null
                                              : () => _sharePages([idx]),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                if (_pages.isNotEmpty)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _exporting
                              ? null
                              : () => _sharePages(
                                  List.generate(_pages.length, (i) => i),
                                ),
                          icon: _exporting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.ios_share_rounded),
                          label: Text(
                            'حفظ ومشاركة كل الصور (${_pages.length})',
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

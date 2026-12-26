import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/pdf_document_item.dart';
import '../models/pdf_options.dart';
import '../services/pdf_engine_service.dart';
import '../state/app_controller.dart';
import '../widgets/pdf_picker_sheet.dart';
import 'pdf_viewer_screen.dart';

class SplitPdfScreen extends StatefulWidget {
  const SplitPdfScreen({
    super.key,
    required this.controller,
    this.initialDocument,
  });

  final AppController controller;
  final PdfDocumentItem? initialDocument;

  @override
  State<SplitPdfScreen> createState() => _SplitPdfScreenState();
}

class _SplitPdfScreenState extends State<SplitPdfScreen> {
  PdfDocumentItem? _doc;
  Uint8List? _pdfBytes;
  List<RenderedPdfPage> _thumbnails = const [];
  final Set<int> _selectedIndices = {};
  final _rangeController = TextEditingController();
  final _outputNameController = TextEditingController();

  bool _loadingThumbnails = false;
  bool _extracting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialDocument != null) {
      _loadDocument(widget.initialDocument!);
    }
  }

  @override
  void dispose() {
    _rangeController.dispose();
    _outputNameController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    final picked = await showPdfPickerSheet(
      context,
      widget.controller,
      title: 'اختر ملف PDF للتقسيم',
    );
    if (picked != null && mounted) {
      await _loadDocument(picked);
    }
  }

  Future<void> _loadDocument(PdfDocumentItem doc) async {
    setState(() {
      _doc = doc;
      _loadingThumbnails = true;
      _thumbnails = const [];
      _selectedIndices.clear();
      _rangeController.clear();
      _outputNameController.text = '${doc.displayName}_مستخرج';
    });

    try {
      final bytes = await File(doc.path).readAsBytes();
      final thumbs = await widget.controller.engine.rasterizePages(
        bytes,
        dpi: 72,
      );
      if (!mounted) return;
      setState(() {
        _pdfBytes = bytes;
        _thumbnails = thumbs;
        if (thumbs.isNotEmpty) {
          _selectedIndices.add(0);
          _syncRangeField();
        }
        _loadingThumbnails = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingThumbnails = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('تعذر تحميل الصفحات: $e')));
    }
  }

  void _syncRangeField() {
    final sorted = _selectedIndices.toList()..sort();
    _rangeController.text = sorted.map((i) => '${i + 1}').join(', ');
  }

  void _applyRangeText() {
    try {
      final indices = PageRangeParser.parse(
        _rangeController.text,
        _thumbnails.length,
      );
      setState(() {
        _selectedIndices
          ..clear()
          ..addAll(indices);
      });
    } on FormatException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _extractSelected() async {
    if (_pdfBytes == null || _selectedIndices.isEmpty) return;

    setState(() => _extracting = true);
    try {
      final sorted = _selectedIndices.toList()..sort();
      final outBytes = await widget.controller.engine.extractPages(
        _pdfBytes!,
        sorted,
        title: _outputNameController.text.trim(),
      );

      final saved = await widget.controller.savePdf(
        outBytes,
        _outputNameController.text.trim().isEmpty
            ? '${_doc!.displayName}_مستخرج'
            : _outputNameController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم استخراج ${sorted.length} صفحة وحفظ "${saved.displayName}"',
          ),
        ),
      );
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              PdfViewerScreen(document: saved, controller: widget.controller),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('فشل استخراج الصفحات: $e')));
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقسيم واستخراج صفحات'),
        actions: [
          TextButton.icon(
            onPressed: _pickDocument,
            icon: const Icon(Icons.swap_horiz_rounded),
            label: Text(_doc == null ? 'اختيار ملف' : 'تغيير الملف'),
          ),
        ],
      ),
      body: _doc == null
          ? Center(
              child: FilledButton.tonalIcon(
                onPressed: _pickDocument,
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: const Text('اختر ملف PDF للبدء'),
              ),
            )
          : _loadingThumbnails
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_doc!.displayName} (${_thumbnails.length} صفحة)',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _rangeController,
                              decoration: const InputDecoration(
                                labelText: 'نطاق الصفحات (مثال: 1-3, 5)',
                                isDense: true,
                              ),
                              onSubmitted: (_) => _applyRangeText(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonal(
                            onPressed: _applyRangeText,
                            child: const Text('تطبيق'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          ActionChip(
                            label: const Text('تحديد الكل'),
                            onPressed: () {
                              setState(() {
                                _selectedIndices
                                  ..clear()
                                  ..addAll(
                                    List.generate(_thumbnails.length, (i) => i),
                                  );
                                _syncRangeField();
                              });
                            },
                          ),
                          ActionChip(
                            label: const Text('الفردية'),
                            onPressed: () {
                              setState(() {
                                _selectedIndices
                                  ..clear()
                                  ..addAll(
                                    List.generate(
                                      _thumbnails.length,
                                      (i) => i,
                                    ).where((i) => i.isEven),
                                  );
                                _syncRangeField();
                              });
                            },
                          ),
                          ActionChip(
                            label: const Text('الزوجية'),
                            onPressed: () {
                              setState(() {
                                _selectedIndices
                                  ..clear()
                                  ..addAll(
                                    List.generate(
                                      _thumbnails.length,
                                      (i) => i,
                                    ).where((i) => i.isOdd),
                                  );
                                _syncRangeField();
                              });
                            },
                          ),
                          ActionChip(
                            label: const Text('مسح التحديد'),
                            onPressed: () {
                              setState(() {
                                _selectedIndices.clear();
                                _rangeController.clear();
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                    itemCount: _thumbnails.length,
                    itemBuilder: (_, index) {
                      final selected = _selectedIndices.contains(index);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (selected) {
                              _selectedIndices.remove(index);
                            } else {
                              _selectedIndices.add(index);
                            }
                            _syncRangeField();
                          });
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.grey.shade300,
                              width: selected ? 2.5 : 1,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.memory(
                                    _thumbnails[index].pngBytes,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: CircleAvatar(
                                  radius: 12,
                                  backgroundColor: selected
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.black54,
                                  child: selected
                                      ? const Icon(
                                          Icons.check,
                                          size: 14,
                                          color: Colors.white,
                                        )
                                      : Text(
                                          '${index + 1}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.white,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(
                          context,
                        ).dividerColor.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: _outputNameController,
                          decoration: const InputDecoration(
                            labelText: 'اسم الملف المستخرج',
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _extracting || _selectedIndices.isEmpty
                                ? null
                                : _extractSelected,
                            icon: _extracting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.content_cut_rounded),
                            label: Text(
                              _extracting
                                  ? 'جاري الاستخراج...'
                                  : 'استخراج (${_selectedIndices.length}) صفحة',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

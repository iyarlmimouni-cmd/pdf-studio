import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';

import '../models/pdf_document_item.dart';
import '../state/app_controller.dart';
import '../widgets/pdf_picker_sheet.dart';
import 'pdf_viewer_screen.dart';

class WatermarkPdfScreen extends StatefulWidget {
  const WatermarkPdfScreen({
    super.key,
    required this.controller,
    this.initialDocument,
  });

  final AppController controller;
  final PdfDocumentItem? initialDocument;

  @override
  State<WatermarkPdfScreen> createState() => _WatermarkPdfScreenState();
}

class _WatermarkPdfScreenState extends State<WatermarkPdfScreen> {
  PdfDocumentItem? _doc;
  final _watermarkController = TextEditingController(text: 'نسخة أصلية');
  final _nameController = TextEditingController();

  double _opacity = 0.25;
  double _angle = -35;
  double _fontSize = 48;
  int _colorIdx = 0;
  bool _processing = false;

  static const _presets = ['سري', 'مسودة', 'نسخة أصلية', 'للمراجعة', 'CONFIDENTIAL'];

  static const _colors = <({String label, Color uiColor, PdfColor pdfColor})>[
    (label: 'أحمر', uiColor: Color(0xFFC62828), pdfColor: PdfColors.red700),
    (label: 'أزرق', uiColor: Color(0xFF1D4ED8), pdfColor: PdfColors.blue700),
    (label: 'رمادي', uiColor: Color(0xFF475569), pdfColor: PdfColors.grey700),
    (label: 'أخضر', uiColor: Color(0xFF0F766E), pdfColor: PdfColors.teal700),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialDocument != null) {
      _doc = widget.initialDocument;
      _nameController.text = '${_doc!.displayName}_علامة_مائية';
    }
  }

  @override
  void dispose() {
    _watermarkController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    final doc = await showPdfPickerSheet(
      context,
      widget.controller,
      title: 'اختر ملف PDF لإضافة علامة مائية',
    );
    if (doc != null && mounted) {
      setState(() {
        _doc = doc;
        _nameController.text = '${doc.displayName}_علامة_مائية';
      });
    }
  }

  Future<void> _applyWatermark() async {
    if (_doc == null) return;
    final text = _watermarkController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال نص العلامة المائية')),
      );
      return;
    }

    setState(() => _processing = true);
    try {
      final sourceBytes = await File(_doc!.path).readAsBytes();
      final outBytes = await widget.controller.engine.addWatermark(
        sourceBytes,
        watermarkText: text,
        opacity: _opacity,
        angleDegrees: _angle,
        fontSize: _fontSize,
        color: _colors[_colorIdx].pdfColor,
      );

      final saved = await widget.controller.savePdf(
        outBytes,
        _nameController.text.trim().isEmpty
            ? '${_doc!.displayName}_علامة_مائية'
            : _nameController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ "${saved.displayName}" بالعلامة المائية')),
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
      ).showSnackBar(SnackBar(content: Text('تعذر إضافة العلامة المائية: $e')));
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة علامة مائية')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded),
              title: Text(_doc?.displayName ?? 'لم يتم اختيار ملف بعد'),
              subtitle: Text(
                _doc?.formattedSize ?? 'اختر ملف PDF لتطبيق العلامة المائية عليه',
              ),
              trailing: FilledButton.tonal(
                onPressed: _pickDocument,
                child: Text(_doc == null ? 'اختيار' : 'تغيير'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _watermarkController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'نص العلامة المائية',
                      prefixIcon: Icon(Icons.branding_watermark_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _presets
                        .map(
                          (preset) => ActionChip(
                            label: Text(preset),
                            onPressed: () {
                              setState(() => _watermarkController.text = preset);
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 120,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Transform.rotate(
                      angle: _angle * 3.14159265 / 180,
                      child: Opacity(
                        opacity: _opacity,
                        child: Text(
                          _watermarkController.text.trim().isEmpty
                              ? 'معاينة'
                              : _watermarkController.text.trim(),
                          style: TextStyle(
                            fontSize: (_fontSize * 0.65).clamp(16, 40),
                            fontWeight: FontWeight.bold,
                            color: _colors[_colorIdx].uiColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Text('اللون:'),
                      const SizedBox(width: 12),
                      ...List.generate(_colors.length, (i) {
                        final active = i == _colorIdx;
                        return GestureDetector(
                          onTap: () => setState(() => _colorIdx = i),
                          child: Container(
                            width: 28,
                            height: 28,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: BoxDecoration(
                              color: _colors[i].uiColor,
                              shape: BoxShape.circle,
                              border: active
                                  ? Border.all(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                      width: 2.5,
                                    )
                                  : null,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text('الشفافية: ${(_opacity * 100).round()}%'),
                      Expanded(
                        child: Slider(
                          value: _opacity,
                          min: 0.1,
                          max: 0.7,
                          onChanged: (v) => setState(() => _opacity = v),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('الزاوية: ${_angle.round()}°'),
                      Expanded(
                        child: Slider(
                          value: _angle,
                          min: -60,
                          max: 60,
                          onChanged: (v) => setState(() => _angle = v),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('الحجم: ${_fontSize.round()}'),
                      Expanded(
                        child: Slider(
                          value: _fontSize,
                          min: 24,
                          max: 72,
                          onChanged: (v) => setState(() => _fontSize = v),
                        ),
                      ),
                    ],
                  ),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'اسم الملف الناتج',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _processing || _doc == null ? null : _applyWatermark,
              icon: _processing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_fix_high_rounded),
              label: Text(
                _processing ? 'جاري تطبيق العلامة المائية...' : 'تطبيق وحفظ PDF',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

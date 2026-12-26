import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/pdf_document_item.dart';
import '../models/pdf_options.dart';
import '../state/app_controller.dart';
import '../widgets/pdf_picker_sheet.dart';
import '../widgets/signature_pad.dart';
import 'pdf_viewer_screen.dart';

class SignPdfScreen extends StatefulWidget {
  const SignPdfScreen({
    super.key,
    required this.controller,
    this.initialDocument,
  });

  final AppController controller;
  final PdfDocumentItem? initialDocument;

  @override
  State<SignPdfScreen> createState() => _SignPdfScreenState();
}

class _SignPdfScreenState extends State<SignPdfScreen> {
  final _signatureController = SignaturePadController();
  final _nameController = TextEditingController();

  PdfDocumentItem? _doc;
  Uint8List? _pdfBytes;
  int _pageCount = 1;
  int _selectedPageIndex = 0;
  SignaturePlacement _placement = SignaturePlacement.bottomRight;
  Size _padSize = const Size(320, 220);
  bool _loadingDoc = false;
  bool _applying = false;

  static const _penColors = <Color>[
    Color(0xFF0F172A),
    Color(0xFF1D4ED8),
    Color(0xFFC62828),
    Color(0xFF047857),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialDocument != null) {
      _loadDocument(widget.initialDocument!);
    }
  }

  @override
  void dispose() {
    _signatureController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    final doc = await showPdfPickerSheet(
      context,
      widget.controller,
      title: 'اختر ملف PDF للتوقيع',
    );
    if (doc != null && mounted) {
      await _loadDocument(doc);
    }
  }

  Future<void> _loadDocument(PdfDocumentItem doc) async {
    setState(() {
      _doc = doc;
      _loadingDoc = true;
      _nameController.text = '${doc.displayName}_موقع';
    });
    try {
      final bytes = await File(doc.path).readAsBytes();
      final pages = await widget.controller.engine.rasterizePages(
        bytes,
        dpi: 48,
      );
      if (!mounted) return;
      setState(() {
        _pdfBytes = bytes;
        _pageCount = pages.isEmpty ? 1 : pages.length;
        _selectedPageIndex = _pageCount - 1;
        _loadingDoc = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingDoc = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('تعذر تحميل الملف: $e')));
    }
  }

  Future<void> _applySignature() async {
    if (_doc == null || _pdfBytes == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('اختر ملف PDF أولاً')));
      return;
    }
    if (_signatureController.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('يرجى رسم توقيعك أولاً')));
      return;
    }

    setState(() => _applying = true);
    try {
      final sigBytes = await _signatureController.toPngBytes(_padSize);
      if (sigBytes == null) {
        throw StateError('تعذر حفظ صورة التوقيع');
      }

      final signedPdf = await widget.controller.engine.addSignature(
        _pdfBytes!,
        signaturePngBytes: sigBytes,
        targetPageIndex: _selectedPageIndex,
        placement: _placement,
      );

      final saved = await widget.controller.savePdf(
        signedPdf,
        _nameController.text.trim().isEmpty
            ? '${_doc!.displayName}_موقع'
            : _nameController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم توقيع المستند وحفظ "${saved.displayName}"')),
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
      ).showSnackBar(SnackBar(content: Text('تعذر إضافة التوقيع: $e')));
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('توقيع ملف PDF')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded),
              title: Text(_doc?.displayName ?? 'لم يتم اختيار ملف بعد'),
              subtitle: Text(
                _doc == null
                    ? 'اضغط لاختيار ملف PDF من المكتبة أو الجهاز'
                    : _loadingDoc
                    ? 'جاري قراءة عدد الصفحات...'
                    : '$_pageCount صفحة • ${_doc!.formattedSize}',
              ),
              trailing: FilledButton.tonal(
                onPressed: _pickDocument,
                child: Text(_doc == null ? 'اختيار' : 'تغيير'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'لوحة التوقيع اليدوي',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          SignaturePadWidget(
            controller: _signatureController,
            onSizeChanged: (size) => _padSize = size,
          ),
          const SizedBox(height: 10),
          ListenableBuilder(
            listenable: _signatureController,
            builder: (context, _) {
              return Row(
                children: [
                  ..._penColors.map((color) {
                    final active = _signatureController.penColor == color;
                    return GestureDetector(
                      onTap: () => _signatureController.setPenColor(color),
                      child: Container(
                        width: 28,
                        height: 28,
                        margin: const EdgeInsets.only(left: 8),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: active
                              ? Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                  width: 2.5,
                                )
                              : null,
                        ),
                      ),
                    );
                  }),
                  const Spacer(),
                  IconButton(
                    tooltip: 'تراجع',
                    onPressed: _signatureController.isEmpty
                        ? null
                        : _signatureController.undo,
                    icon: const Icon(Icons.undo_rounded),
                  ),
                  TextButton.icon(
                    onPressed: _signatureController.isEmpty
                        ? null
                        : _signatureController.clear,
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    label: const Text('مسح'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (_doc != null)
                    DropdownButtonFormField<int>(
                      initialValue: _selectedPageIndex.clamp(0, _pageCount - 1),
                      decoration: const InputDecoration(
                        labelText: 'الصفحة المستهدفة للتوقيع',
                      ),
                      items: List.generate(
                        _pageCount,
                        (i) => DropdownMenuItem(
                          value: i,
                          child: Text('صفحة ${i + 1}'),
                        ),
                      ),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedPageIndex = v);
                      },
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<SignaturePlacement>(
                    initialValue: _placement,
                    decoration: const InputDecoration(
                      labelText: 'موضع التوقيع في الصفحة',
                    ),
                    items: SignaturePlacement.values
                        .map(
                          (p) =>
                              DropdownMenuItem(value: p, child: Text(p.label)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _placement = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'اسم الملف الموقع الناتج',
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
              onPressed: _applying || _doc == null || _loadingDoc
                  ? null
                  : _applySignature,
              icon: _applying
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.verified_rounded),
              label: Text(_applying ? 'جاري التوقيع...' : 'تطبيق التوقيع وحفظ PDF'),
            ),
          ),
        ],
      ),
    );
  }
}

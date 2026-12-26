import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../models/pdf_options.dart';
import '../state/app_controller.dart';
import 'pdf_viewer_screen.dart';

class _PickedImageItem {
  _PickedImageItem({required this.id, required this.name, required this.bytes});

  final String id;
  final String name;
  final Uint8List bytes;
}

class ImagesToPdfScreen extends StatefulWidget {
  const ImagesToPdfScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ImagesToPdfScreen> createState() => _ImagesToPdfScreenState();
}

class _ImagesToPdfScreenState extends State<ImagesToPdfScreen> {
  final _picker = ImagePicker();
  final _fileNameController = TextEditingController(text: 'مستند_صور');
  final List<_PickedImageItem> _images = [];

  PdfPaperSize _paperSize = PdfPaperSize.a4;
  ImageFitOption _fitOption = ImageFitOption.contain;
  double _margin = 16;
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    _paperSize = widget.controller.defaultPaperSize;
  }

  @override
  void dispose() {
    _fileNameController.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    final files = await _picker.pickMultiImage(imageQuality: 90);
    if (files.isEmpty) return;

    final added = <_PickedImageItem>[];
    for (final file in files) {
      final bytes = await file.readAsBytes();
      added.add(
        _PickedImageItem(
          id: '${DateTime.now().microsecondsSinceEpoch}_${file.name}',
          name: file.name,
          bytes: bytes,
        ),
      );
    }
    if (!mounted) return;
    setState(() => _images.addAll(added));
  }

  Future<void> _captureFromCamera() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 90,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _images.add(
        _PickedImageItem(
          id: '${DateTime.now().microsecondsSinceEpoch}_${file.name}',
          name: file.name,
          bytes: bytes,
        ),
      );
    });
  }

  Future<void> _convertToPdf() async {
    if (_images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر صورة واحدة على الأقل أولاً')),
      );
      return;
    }

    setState(() => _generating = true);
    try {
      final pdfBytes = await widget.controller.engine.createPdfFromImages(
        imagesBytes: _images.map((e) => e.bytes).toList(),
        paperSize: _paperSize,
        margin: _margin,
        fitOption: _fitOption,
        title: _fileNameController.text.trim(),
      );

      final doc = await widget.controller.savePdf(
        pdfBytes,
        _fileNameController.text.trim().isEmpty
            ? 'مستند_صور'
            : _fileNameController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم إنشاء "${doc.displayName}" بنجاح')),
      );
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              PdfViewerScreen(document: doc, controller: widget.controller),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('فشل التحويل: $e')));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تحويل الصور إلى PDF')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _pickFromGallery,
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('من المعرض'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _captureFromCamera,
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('تصوير بالكاميرا'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _images.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'أضف صوراً من المعرض أو صوّر مستنداتك بالكاميرا',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'يمكنك إعادة ترتيب الصور بالسحب قبل تحويلها إلى ملف PDF واحد.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: _images.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final item = _images.removeAt(oldIndex);
                        _images.insert(newIndex, item);
                      });
                    },
                    itemBuilder: (_, index) {
                      final item = _images[index];
                      return Card(
                        key: ValueKey(item.id),
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              item.bytes,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                            ),
                          ),
                          title: Text(
                            'صفحة ${index + 1}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded),
                                onPressed: () =>
                                    setState(() => _images.removeAt(index)),
                              ),
                              const Icon(Icons.drag_handle_rounded),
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
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _fileNameController,
                    decoration: const InputDecoration(
                      labelText: 'اسم ملف PDF الناتج',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<PdfPaperSize>(
                          initialValue: _paperSize,
                          decoration: const InputDecoration(
                            labelText: 'الحجم',
                            isDense: true,
                          ),
                          items: PdfPaperSize.values
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s.label),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _paperSize = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<ImageFitOption>(
                          initialValue: _fitOption,
                          decoration: const InputDecoration(
                            labelText: 'الملاءمة',
                            isDense: true,
                          ),
                          items: ImageFitOption.values
                              .map(
                                (f) => DropdownMenuItem(
                                  value: f,
                                  child: Text(f.label),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _fitOption = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('الهامش: ${_margin.round()}'),
                      Expanded(
                        child: Slider(
                          value: _margin,
                          min: 0,
                          max: 48,
                          divisions: 6,
                          onChanged: (v) => setState(() => _margin = v),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _generating || _images.isEmpty
                          ? null
                          : _convertToPdf,
                      icon: _generating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.picture_as_pdf_rounded),
                      label: Text(
                        _generating
                            ? 'جاري التحويل...'
                            : 'تحويل (${_images.length} صور) إلى PDF',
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

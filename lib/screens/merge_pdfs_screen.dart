import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/pdf_document_item.dart';
import '../state/app_controller.dart';
import '../widgets/pdf_picker_sheet.dart';
import 'pdf_viewer_screen.dart';

class MergePdfsScreen extends StatefulWidget {
  const MergePdfsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<MergePdfsScreen> createState() => _MergePdfsScreenState();
}

class _MergePdfsScreenState extends State<MergePdfsScreen> {
  final List<PdfDocumentItem> _selectedDocs = [];
  final _nameController = TextEditingController(text: 'ملف_مدمج');
  bool _merging = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addPdf() async {
    final doc = await showPdfPickerSheet(
      context,
      widget.controller,
      title: 'أضف ملف PDF للدمج',
    );
    if (doc != null && mounted) {
      setState(() => _selectedDocs.add(doc));
    }
  }

  Future<void> _mergeNow() async {
    if (_selectedDocs.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر ملفين على الأقل لإتمام الدمج')),
      );
      return;
    }

    setState(() => _merging = true);
    try {
      final fileBuffers = <Uint8List>[];
      for (final doc in _selectedDocs) {
        fileBuffers.add(await File(doc.path).readAsBytes());
      }

      final mergedBytes = await widget.controller.engine.mergePdfs(
        fileBuffers,
        title: _nameController.text.trim(),
      );

      final saved = await widget.controller.savePdf(
        mergedBytes,
        _nameController.text.trim().isEmpty
            ? 'ملف_مدمج'
            : _nameController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم الدمج وحفظ "${saved.displayName}"')),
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
      ).showSnackBar(SnackBar(content: Text('تعذر دمج الملفات: $e')));
    } finally {
      if (mounted) setState(() => _merging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('دمج ملفات PDF'),
        actions: [
          TextButton.icon(
            onPressed: _addPdf,
            icon: const Icon(Icons.add_rounded),
            label: const Text('إضافة ملف'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _selectedDocs.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.merge_type_rounded,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'اختر ملفين أو أكثر لدمجها بالترتيب',
                            style: Theme.of(context).textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.tonalIcon(
                            onPressed: _addPdf,
                            icon: const Icon(Icons.add_circle_outline_rounded),
                            label: const Text('اختيار ملف PDF'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _selectedDocs.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final doc = _selectedDocs.removeAt(oldIndex);
                        _selectedDocs.insert(newIndex, doc);
                      });
                    },
                    itemBuilder: (_, index) {
                      final doc = _selectedDocs[index];
                      return Card(
                        key: ValueKey('${doc.path}_$index'),
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text('${index + 1}'),
                          ),
                          title: Text(
                            doc.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(doc.formattedSize),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () =>
                                    setState(() => _selectedDocs.removeAt(index)),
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
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'اسم الملف المدمج',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _merging || _selectedDocs.length < 2
                          ? null
                          : _mergeNow,
                      icon: _merging
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.call_merge_rounded),
                      label: Text(
                        _merging
                            ? 'جاري الدمج...'
                            : 'دمج ${_selectedDocs.length} ملفات الآن',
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

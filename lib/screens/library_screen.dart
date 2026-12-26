import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/pdf_document_item.dart';
import '../state/app_controller.dart';
import 'create_pdf_screen.dart';
import 'images_to_pdf_screen.dart';
import 'pdf_viewer_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _importFromDevice() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked == null || picked.path == null) return;

    final doc = await widget.controller.importPdfFromPath(
      picked.path!,
      preferredName: picked.name,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم استيراد "${doc.displayName}" إلى المكتبة')),
    );
  }

  Future<void> _renameDoc(PdfDocumentItem doc) async {
    final ctrl = TextEditingController(text: doc.displayName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة تسمية الملف'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'الاسم الجديد'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (newName != null && newName.isNotEmpty) {
      await widget.controller.renameDocument(doc, newName);
    }
  }

  Future<void> _confirmDelete(PdfDocumentItem doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الملف'),
        content: Text('هل تريد حذف "${doc.displayName}" نهائياً من المكتبة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.deleteDocument(doc);
    }
  }

  Future<void> _shareDoc(PdfDocumentItem doc) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(doc.path)], text: doc.displayName),
    );
  }

  Future<void> _printDoc(PdfDocumentItem doc) async {
    final bytes = await File(doc.path).readAsBytes();
    await Printing.layoutPdf(name: doc.name, onLayout: (_) async => bytes);
  }

  void _openDoc(PdfDocumentItem doc) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            PdfViewerScreen(document: doc, controller: widget.controller),
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes بايت';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} ك.ب';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} م.ب';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final docs = widget.controller.filteredDocuments;
        final allCount = widget.controller.allDocuments.length;
        final favCount = widget.controller.allDocuments
            .where((d) => d.isFavorite)
            .length;
        final scheme = Theme.of(context).colorScheme;

        return RefreshIndicator(
          onRefresh: widget.controller.refreshDocuments,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              scheme.primary,
                              scheme.primary.withValues(alpha: 0.8),
                            ],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'مكتبة ملفات PDF',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: scheme.primary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: _importFromDevice,
                                  icon: const Icon(
                                    Icons.file_upload_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('استيراد'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                _StatPill(
                                  label: 'الملفات',
                                  value: '$allCount',
                                ),
                                const SizedBox(width: 10),
                                _StatPill(
                                  label: 'المفضلة',
                                  value: '$favCount',
                                ),
                                const SizedBox(width: 10),
                                _StatPill(
                                  label: 'المساحة',
                                  value: _formatBytes(
                                    widget.controller.totalStorageBytes,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionChip(
                              icon: Icons.edit_document,
                              label: 'إنشاء مستند',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CreatePdfScreen(
                                    controller: widget.controller,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionChip(
                              icon: Icons.document_scanner_rounded,
                              label: 'صور إلى PDF',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ImagesToPdfScreen(
                                    controller: widget.controller,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _searchController,
                        onChanged: widget.controller.setSearchQuery,
                        decoration: InputDecoration(
                          hintText: 'ابحث في ملفات PDF...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: widget.controller.searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    _searchController.clear();
                                    widget.controller.setSearchQuery('');
                                  },
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          FilterChip(
                            label: const Text('المفضلة فقط'),
                            avatar: Icon(
                              widget.controller.favoritesOnly
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 18,
                            ),
                            selected: widget.controller.favoritesOnly,
                            onSelected: (_) =>
                                widget.controller.toggleFavoritesOnly(),
                          ),
                          const Spacer(),
                          PopupMenuButton<LibrarySortOrder>(
                            initialValue: widget.controller.sortOrder,
                            onSelected: widget.controller.setSortOrder,
                            child: Chip(
                              avatar: const Icon(Icons.sort_rounded, size: 18),
                              label: Text(
                                'ترتيب: ${widget.controller.sortOrder.label}',
                              ),
                            ),
                            itemBuilder: (_) => LibrarySortOrder.values
                                .map(
                                  (order) => PopupMenuItem(
                                    value: order,
                                    child: Text(order.label),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.controller.isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (docs.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.controller.searchQuery.isNotEmpty ||
                                    widget.controller.favoritesOnly
                                ? 'لا توجد ملفات مطابقة للبحث'
                                : 'مكتبتك فارغة حالياً',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'أنشئ مستنداً جديداً أو استورد ملف PDF من جهازك.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  sliver: SliverList.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final doc = docs[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          leading: Container(
                            width: 48,
                            height: 54,
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.picture_as_pdf_rounded,
                              color: scheme.primary,
                              size: 28,
                            ),
                          ),
                          title: Text(
                            doc.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${doc.formattedSize}  •  ${doc.formattedDate}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'مفضلة',
                                icon: Icon(
                                  doc.isFavorite
                                      ? Icons.star_rounded
                                      : Icons.star_border_rounded,
                                  color: doc.isFavorite
                                      ? Colors.amber.shade700
                                      : null,
                                ),
                                onPressed: () =>
                                    widget.controller.toggleFavorite(doc),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (action) {
                                  switch (action) {
                                    case 'open':
                                      _openDoc(doc);
                                    case 'rename':
                                      _renameDoc(doc);
                                    case 'duplicate':
                                      widget.controller.duplicateDocument(doc);
                                    case 'share':
                                      _shareDoc(doc);
                                    case 'print':
                                      _printDoc(doc);
                                    case 'delete':
                                      _confirmDelete(doc);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'open',
                                    child: Text('فتح القارئ'),
                                  ),
                                  PopupMenuItem(
                                    value: 'rename',
                                    child: Text('إعادة تسمية'),
                                  ),
                                  PopupMenuItem(
                                    value: 'duplicate',
                                    child: Text('إنشاء نسخة'),
                                  ),
                                  PopupMenuItem(
                                    value: 'share',
                                    child: Text('مشاركة'),
                                  ),
                                  PopupMenuItem(
                                    value: 'print',
                                    child: Text('طباعة'),
                                  ),
                                  PopupMenuDivider(),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'حذف',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          onTap: () => _openDoc(doc),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.88),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/pdf_document_item.dart';
import '../services/pdf_engine_service.dart';
import '../state/app_controller.dart';
import 'pdf_to_images_screen.dart';
import 'sign_pdf_screen.dart';
import 'split_pdf_screen.dart';
import 'watermark_pdf_screen.dart';

class PdfViewerScreen extends StatefulWidget {
  const PdfViewerScreen({
    super.key,
    required this.document,
    required this.controller,
  });

  final PdfDocumentItem document;
  final AppController controller;

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final PageController _pageController = PageController();
  List<RenderedPdfPage> _pages = const [];
  Uint8List? _pdfBytes;
  bool _loading = true;
  String? _error;
  int _currentPage = 0;
  bool _nightMode = false;
  bool _verticalScroll = false;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadPdf() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bytes = await File(widget.document.path).readAsBytes();
      final rendered = await widget.controller.engine.rasterizePages(
        bytes,
        dpi: 150,
      );
      if (!mounted) return;
      setState(() {
        _pdfBytes = bytes;
        _pages = rendered;
        _currentPage = 0;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر فتح ملف PDF: $e';
        _loading = false;
      });
    }
  }

  Future<void> _shareDocument() async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(widget.document.path)],
        text: widget.document.displayName,
      ),
    );
  }

  Future<void> _printDocument() async {
    final bytes = _pdfBytes ?? await File(widget.document.path).readAsBytes();
    await Printing.layoutPdf(
      name: widget.document.name,
      onLayout: (_) async => bytes,
    );
  }

  Future<void> _showJumpToPageDialog() async {
    if (_pages.isEmpty) return;
    final textController = TextEditingController(text: '${_currentPage + 1}');
    final target = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('الانتقال إلى صفحة'),
        content: TextField(
          controller: textController,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'رقم الصفحة (1 - ${_pages.length})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(textController.text.trim());
              if (value != null && value >= 1 && value <= _pages.length) {
                Navigator.of(ctx).pop(value - 1);
              }
            },
            child: const Text('انتقال'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (target != null && mounted) {
      setState(() => _currentPage = target);
      if (!_verticalScroll && _pageController.hasClients) {
        _pageController.animateToPage(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    }
  }

  void _openTool(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.document.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (_pages.isNotEmpty)
              Text(
                'صفحة ${_currentPage + 1} من ${_pages.length} • ${widget.document.formattedSize}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _nightMode ? 'الوضع العادي' : 'الوضع الليلي للقراءة',
            icon: Icon(
              _nightMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () => setState(() => _nightMode = !_nightMode),
          ),
          IconButton(
            tooltip: _verticalScroll ? 'تصفح بالصفحة' : 'تمرير عمودي',
            icon: Icon(
              _verticalScroll
                  ? Icons.view_carousel_rounded
                  : Icons.view_day_rounded,
            ),
            onPressed: () => setState(() => _verticalScroll = !_verticalScroll),
          ),
          PopupMenuButton<String>(
            tooltip: 'أدوات سريعة',
            onSelected: (action) {
              switch (action) {
                case 'share':
                  _shareDocument();
                case 'print':
                  _printDocument();
                case 'sign':
                  _openTool(
                    SignPdfScreen(
                      controller: widget.controller,
                      initialDocument: widget.document,
                    ),
                  );
                case 'watermark':
                  _openTool(
                    WatermarkPdfScreen(
                      controller: widget.controller,
                      initialDocument: widget.document,
                    ),
                  );
                case 'split':
                  _openTool(
                    SplitPdfScreen(
                      controller: widget.controller,
                      initialDocument: widget.document,
                    ),
                  );
                case 'images':
                  _openTool(
                    PdfToImagesScreen(
                      controller: widget.controller,
                      initialDocument: widget.document,
                    ),
                  );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'share',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.share_rounded),
                  title: Text('مشاركة الملف'),
                ),
              ),
              PopupMenuItem(
                value: 'print',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.print_rounded),
                  title: Text('طباعة'),
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'sign',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.draw_rounded),
                  title: Text('توقيع المستند'),
                ),
              ),
              PopupMenuItem(
                value: 'watermark',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.branding_watermark_rounded),
                  title: Text('إضافة علامة مائية'),
                ),
              ),
              PopupMenuItem(
                value: 'split',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.content_cut_rounded),
                  title: Text('تقسيم واستخراج صفحات'),
                ),
              ),
              PopupMenuItem(
                value: 'images',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.photo_library_rounded),
                  title: Text('تصدير الصفحات كصور'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _pages.length > 1
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _currentPage > 0
                          ? () {
                              final next = _currentPage - 1;
                              setState(() => _currentPage = next);
                              if (!_verticalScroll && _pageController.hasClients) {
                                _pageController.animateToPage(
                                  next,
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOut,
                                );
                              }
                            }
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                      tooltip: 'الصفحة السابقة',
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _pages.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final selected = idx == _currentPage;
                            return GestureDetector(
                              onTap: () {
                                setState(() => _currentPage = idx);
                                if (!_verticalScroll &&
                                    _pageController.hasClients) {
                                  _pageController.animateToPage(
                                    idx,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                  );
                                }
                              },
                              child: Container(
                                width: 40,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: selected
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.grey.shade400,
                                    width: selected ? 2.2 : 1,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: Image.memory(
                                    _pages[idx].pngBytes,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _currentPage < _pages.length - 1
                          ? () {
                              final next = _currentPage + 1;
                              setState(() => _currentPage = next);
                              if (!_verticalScroll && _pageController.hasClients) {
                                _pageController.animateToPage(
                                  next,
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOut,
                                );
                              }
                            }
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      tooltip: 'الصفحة التالية',
                    ),
                    TextButton(
                      onPressed: _showJumpToPageDialog,
                      child: Text('${_currentPage + 1}/${_pages.length}'),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('جاري تحميل صفحات المستند...'),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 56,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadPdf,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }

    if (_pages.isEmpty) {
      return const Center(child: Text('هذا الملف لا يحتوي على أي صفحات.'));
    }

    Widget renderPageCard(RenderedPdfPage page, int index) {
      Widget img = Image.memory(page.pngBytes, fit: BoxFit.contain);
      if (_nightMode) {
        img = ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            -1, 0, 0, 0, 255,
            0, -1, 0, 0, 255,
            0, 0, -1, 0, 255,
            0, 0, 0, 1, 0,
          ]),
          child: img,
        );
      }

      return Container(
        margin: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _nightMode ? Colors.black : Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(10), child: img),
      );
    }

    if (_verticalScroll) {
      return Container(
        color: _nightMode
            ? const Color(0xFF090D16)
            : Theme.of(context).scaffoldBackgroundColor,
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: _pages.length,
            itemBuilder: (_, index) => Column(
              children: [
                renderPageCard(_pages[index], index),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'صفحة ${index + 1} من ${_pages.length}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      color: _nightMode
          ? const Color(0xFF090D16)
          : Theme.of(context).scaffoldBackgroundColor,
      child: PageView.builder(
        controller: _pageController,
        itemCount: _pages.length,
        onPageChanged: (index) => setState(() => _currentPage = index),
        itemBuilder: (_, index) => InteractiveViewer(
          minScale: 0.9,
          maxScale: 4.5,
          child: Center(child: renderPageCard(_pages[index], index)),
        ),
      ),
    );
  }
}

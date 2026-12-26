import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';

import '../models/pdf_options.dart';
import '../state/app_controller.dart';
import 'pdf_viewer_screen.dart';

class CreatePdfScreen extends StatefulWidget {
  const CreatePdfScreen({
    super.key,
    required this.controller,
    this.showAppBar = true,
  });

  final AppController controller;
  final bool showAppBar;

  @override
  State<CreatePdfScreen> createState() => _CreatePdfScreenState();
}

class _CreatePdfScreenState extends State<CreatePdfScreen> {
  final _titleController = TextEditingController();
  final _subtitleController = TextEditingController();
  final _authorController = TextEditingController();
  final _bodyController = TextEditingController();
  final _currencyController = TextEditingController(text: 'ر.س');

  DocumentTemplate _template = DocumentTemplate.report;
  PdfPaperSize _paperSize = PdfPaperSize.a4;
  bool _isRtl = true;
  double _fontSize = 13;
  bool _showHeader = true;
  bool _showPageNumbers = true;
  int _selectedColorIndex = 0;
  bool _saving = false;

  final List<InvoiceLineItem> _invoiceItems = [];

  static const _accentPalette = <({String name, Color uiColor, PdfColor pdfColor})>[
    (
      name: 'أزرق رسمي',
      uiColor: Color(0xFF1E3A8A),
      pdfColor: PdfColor.fromInt(0xFF1E3A8A),
    ),
    (
      name: 'أحمر PDF',
      uiColor: Color(0xFFC62828),
      pdfColor: PdfColor.fromInt(0xFFC62828),
    ),
    (
      name: 'أخضر زمردي',
      uiColor: Color(0xFF0F766E),
      pdfColor: PdfColor.fromInt(0xFF0F766E),
    ),
    (
      name: 'رمادي داكن',
      uiColor: Color(0xFF334155),
      pdfColor: PdfColor.fromInt(0xFF334155),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _paperSize = widget.controller.defaultPaperSize;
    _applyTemplate(DocumentTemplate.report);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _authorController.dispose();
    _bodyController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  void _applyTemplate(DocumentTemplate template) {
    setState(() {
      _template = template;
      _invoiceItems.clear();

      switch (template) {
        case DocumentTemplate.blank:
          _titleController.text = 'مستند جديد';
          _subtitleController.text = '';
          _authorController.text = '';
          _bodyController.text = '';
        case DocumentTemplate.report:
          _titleController.text = 'تقرير الإنجاز الشهري';
          _subtitleController.text = 'ملخص تنفيذي للأهداف والنتائج المحققة';
          _authorController.text = 'فريق العمل';
          _bodyController.text = '''# الملخص التنفيذي
يستعرض هذا التقرير أبرز الإنجازات والتطورات التي تم تحقيقها خلال الفترة الحالية مع توصيات المرحلة القادمة.

# أبرز الإنجازات
- إتمام المرحلة الأولى من المشروع وفق الجدول الزمني المحدد.
- تحسين جودة الأداء وتقليل زمن الاستجابة بنسبة 30%.
- تجهيز خطة العمل التفصيلية للربع القادم.

# الخطوات القادمة
يرجى مراجعة البنود أعلاه ومشاركة أي ملاحظات قبل الاجتماع القادم.''';
        case DocumentTemplate.invoice:
          _titleController.text = 'فاتورة خدمات رقم #1042';
          _subtitleController.text = 'العميل: شركة الأفق للتقنية';
          _authorController.text = 'مؤسسة الحلول الرقمية';
          _bodyController.text =
              'شكراً لتعاملكم معنا. فيما يلي تفاصيل الخدمات المقدمة والمبلغ المستحق:';
          _invoiceItems.addAll(const [
            InvoiceLineItem(
              description: 'تصميم واجهة تطبيق جوال',
              quantity: 1,
              unitPrice: 1200,
            ),
            InvoiceLineItem(
              description: 'تطوير وبرمجة وتجهيز التطبيق',
              quantity: 1,
              unitPrice: 2500,
            ),
            InvoiceLineItem(
              description: 'دعم فني وصيانة شهرية',
              quantity: 2,
              unitPrice: 350,
            ),
          ]);
        case DocumentTemplate.letter:
          _titleController.text = 'خطاب رسمي';
          _subtitleController.text = 'الموضوع: طلب تعاون وشراكة';
          _authorController.text = 'الاسم / المسمى الوظيفي';
          _bodyController.text = '''السادة / المحترمين،
تحية طيبة وبعد،،

يسعدنا التواصل معكم لطرح مبادرة تعاون مشترك تهدف إلى تطوير الخدمات وتحقيق قيمة مضافة للطرفين.

نأمل تحديد موعد مناسب لمناقشة التفاصيل وتبادل المقترحات في أقرب فرصة ممكنة.

وتفضلوا بقبول فائق الاحترام والتقدير.''';
      }
    });
  }

  Future<void> _addInvoiceItemDialog() async {
    final descCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();

    final item = await showDialog<InvoiceLineItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة بند للفاتورة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'وصف الخدمة أو المنتج'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'الكمية'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'السعر'),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final desc = descCtrl.text.trim();
              final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
              final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
              if (desc.isEmpty || qty <= 0 || price < 0) return;
              Navigator.of(ctx).pop(
                InvoiceLineItem(
                  description: desc,
                  quantity: qty,
                  unitPrice: price,
                ),
              );
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );

    descCtrl.dispose();
    qtyCtrl.dispose();
    priceCtrl.dispose();

    if (item != null) {
      setState(() => _invoiceItems.add(item));
    }
  }

  Future<void> _generateAndSave() async {
    final title = _titleController.text.trim();
    if (title.isEmpty && _bodyController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى كتابة عنوان أو محتوى للمستند أولاً')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final accent = _accentPalette[_selectedColorIndex].pdfColor;
      final bytes = await widget.controller.engine.createDocumentFromText(
        title: title.isEmpty ? 'مستند جديد' : title,
        subtitle: _subtitleController.text.trim(),
        author: _authorController.text.trim(),
        body: _bodyController.text,
        paperSize: _paperSize,
        isRtl: _isRtl,
        fontSize: _fontSize,
        showHeader: _showHeader,
        showPageNumbers: _showPageNumbers,
        accentColor: accent,
        invoiceItems: _template == DocumentTemplate.invoice
            ? _invoiceItems
            : const [],
        currencyLabel: _currencyController.text.trim().isEmpty
            ? 'ر.س'
            : _currencyController.text.trim(),
      );

      final savedDoc = await widget.controller.savePdf(
        bytes,
        title.isEmpty ? 'مستند_جديد' : title,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ "${savedDoc.displayName}" في المكتبة')),
      );
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(
            document: savedDoc,
            controller: widget.controller,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء إنشاء الملف: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Text(
          'اختر قالباً جاهزاً',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: DocumentTemplate.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final tpl = DocumentTemplate.values[idx];
              final selected = tpl == _template;
              return ChoiceChip(
                label: Text(tpl.title),
                selected: selected,
                onSelected: (_) => _applyTemplate(tpl),
              );
            },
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
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'عنوان المستند',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _subtitleController,
                  decoration: const InputDecoration(
                    labelText: 'عنوان فرعي (اختياري)',
                    prefixIcon: Icon(Icons.subtitles_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _authorController,
                  decoration: const InputDecoration(
                    labelText: 'اسم الكاتب / الجهة (اختياري)',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bodyController,
                  maxLines: 8,
                  minLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'محتوى المستند',
                    alignLabelWithHint: true,
                    helperText:
                        'تلميح: ابدأ السطر بـ "# " لعنوان فرعي أو "- " لنقطة في قائمة.',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_template == DocumentTemplate.invoice) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'بنود الفاتورة',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: TextField(
                          controller: _currencyController,
                          decoration: const InputDecoration(
                            labelText: 'العملة',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonalIcon(
                        onPressed: _addInvoiceItemDialog,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('بند'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_invoiceItems.isEmpty)
                    const Text('لا توجد بنود بعد. اضغط على "+ بند" للإضافة.')
                  else
                    ...List.generate(_invoiceItems.length, (i) {
                      final item = _invoiceItems[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.description),
                        subtitle: Text(
                          'الكمية: ${item.quantity} × ${item.unitPrice.toStringAsFixed(2)} = ${item.total.toStringAsFixed(2)} ${_currencyController.text}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () =>
                              setState(() => _invoiceItems.removeAt(i)),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'خيارات التصميم والصفحة',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('اللون المميز:'),
                    const SizedBox(width: 12),
                    ...List.generate(_accentPalette.length, (idx) {
                      final item = _accentPalette[idx];
                      final selected = idx == _selectedColorIndex;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedColorIndex = idx),
                        child: Container(
                          width: 30,
                          height: 30,
                          margin: const EdgeInsets.only(left: 8),
                          decoration: BoxDecoration(
                            color: item.uiColor,
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                    width: 2.5,
                                  )
                                : null,
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<PdfPaperSize>(
                        initialValue: _paperSize,
                        decoration: const InputDecoration(
                          labelText: 'حجم الورق',
                        ),
                        items: PdfPaperSize.values
                            .map(
                              (size) => DropdownMenuItem(
                                value: size,
                                child: Text(size.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _paperSize = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: true, label: Text('عربي')),
                          ButtonSegment(value: false, label: Text('English')),
                        ],
                        selected: {_isRtl},
                        onSelectionChanged: (set) =>
                            setState(() => _isRtl = set.first),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('حجم الخط: ${_fontSize.round()}'),
                    Expanded(
                      child: Slider(
                        value: _fontSize,
                        min: 10,
                        max: 20,
                        divisions: 10,
                        label: '${_fontSize.round()}',
                        onChanged: (v) => setState(() => _fontSize = v),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إظهار الترويسة العلوية'),
                  value: _showHeader,
                  onChanged: (v) => setState(() => _showHeader = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ترقيم الصفحات تلقائياً'),
                  value: _showPageNumbers,
                  onChanged: (v) => setState(() => _showPageNumbers = v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _saving ? null : _generateAndSave,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf_rounded),
            label: Text(_saving ? 'جاري إنشاء ملف PDF...' : 'إنشاء وحفظ PDF'),
          ),
        ),
      ],
    );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء مستند PDF')),
      body: content,
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import 'create_pdf_screen.dart';
import 'images_to_pdf_screen.dart';
import 'merge_pdfs_screen.dart';
import 'pdf_to_images_screen.dart';
import 'sign_pdf_screen.dart';
import 'split_pdf_screen.dart';
import 'watermark_pdf_screen.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final tools = <_ToolCardItem>[
      _ToolCardItem(
        title: 'إنشاء مستند PDF',
        subtitle: 'كتابة تقارير وفواتير وخطابات بالعربية والإنجليزية',
        icon: Icons.edit_document,
        color: const Color(0xFF1E3A8A),
        onTap: () => _push(context, CreatePdfScreen(controller: controller)),
      ),
      _ToolCardItem(
        title: 'صور إلى PDF',
        subtitle: 'تحويل صور المعرض أو الكاميرا إلى ملف PDF منظم',
        icon: Icons.document_scanner_rounded,
        color: const Color(0xFF0F766E),
        onTap: () => _push(context, ImagesToPdfScreen(controller: controller)),
      ),
      _ToolCardItem(
        title: 'دمج ملفات PDF',
        subtitle: 'جمع عدة ملفات PDF في مستند واحد بالترتيب الذي تريده',
        icon: Icons.call_merge_rounded,
        color: const Color(0xFFC62828),
        onTap: () => _push(context, MergePdfsScreen(controller: controller)),
      ),
      _ToolCardItem(
        title: 'تقسيم واستخراج',
        subtitle: 'اختيار صفحات معينة أو نطاقات واستخراجها في ملف جديد',
        icon: Icons.content_cut_rounded,
        color: const Color(0xFFB45309),
        onTap: () => _push(context, SplitPdfScreen(controller: controller)),
      ),
      _ToolCardItem(
        title: 'توقيع PDF',
        subtitle: 'رسم توقيعك اليدوي وإضافته على أي صفحة بمرونة',
        icon: Icons.draw_rounded,
        color: const Color(0xFF6D28D9),
        onTap: () => _push(context, SignPdfScreen(controller: controller)),
      ),
      _ToolCardItem(
        title: 'إضافة علامة مائية',
        subtitle: 'حماية ملفاتك بعلامة مائية نصية مخصصة (سري، مسودة...)',
        icon: Icons.branding_watermark_rounded,
        color: const Color(0xFF0369A1),
        onTap: () => _push(context, WatermarkPdfScreen(controller: controller)),
      ),
      _ToolCardItem(
        title: 'PDF إلى صور',
        subtitle: 'تصدير صفحات أي ملف PDF كصور PNG عالية الدقة ومشاركتها',
        icon: Icons.photo_library_rounded,
        color: const Color(0xFFBE185D),
        onTap: () => _push(context, PdfToImagesScreen(controller: controller)),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text(
          'أدوات PDF المتكاملة',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'جميع الأدوات تعمل محلياً على جهازك بسرعة وخصوصية كاملة.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.98,
          ),
          itemCount: tools.length,
          itemBuilder: (_, idx) {
            final item = tools[idx];
            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: item.onTap,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: item.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(item.icon, color: item.color, size: 26),
                      ),
                      const Spacer(),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}

class _ToolCardItem {
  const _ToolCardItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

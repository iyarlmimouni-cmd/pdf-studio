import 'package:material_ui/material_ui.dart';

import '../models/pdf_options.dart';
import '../state/app_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes بايت';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} ك.ب';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} م.ب';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'المظهر والسمة',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_rounded),
                            label: Text('النظام'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_rounded),
                            label: Text('فاتح'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_rounded),
                            label: Text('داكن'),
                          ),
                        ],
                        selected: {controller.themeMode},
                        onSelectionChanged: (s) =>
                            controller.setThemeMode(s.first),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'إعدادات المستندات الافتراضية',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<PdfPaperSize>(
                      initialValue: controller.defaultPaperSize,
                      decoration: const InputDecoration(
                        labelText: 'حجم الورق الافتراضي',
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
                        if (v != null) controller.setDefaultPaperSize(v);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.storage_rounded),
                    title: const Text('مساحة مكتبة PDF'),
                    subtitle: Text(
                      '${controller.allDocuments.length} ملف • ${_formatBytes(controller.totalStorageBytes)}',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.auto_stories_rounded),
                    title: const Text('إنشاء ملف الدليل التجريبي'),
                    subtitle: const Text(
                      'يضيف ملف PDF عربي نموذجي لاختبار القارئ والأدوات',
                    ),
                    trailing: const Icon(Icons.add_circle_outline_rounded),
                    onTap: () async {
                      final doc = await controller.createSampleGuide();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('تم إنشاء "${doc.displayName}"'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.shield_outlined),
                        SizedBox(width: 8),
                        Text(
                          'الخصوصية والمعالجة المحلية',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'تتم جميع عمليات قراءة وإنشاء ودمج وتقسيم وتوقيع ملفات PDF محلياً بالكامل داخل هاتفك دون رفع مستنداتك إلى أي خادم خارجي.',
                    ),
                    SizedBox(height: 8),
                    Text(
                      'ستوديو PDF • الإصدار 1.0.0',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

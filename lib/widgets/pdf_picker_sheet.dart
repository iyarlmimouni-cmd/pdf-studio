import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/pdf_document_item.dart';
import '../state/app_controller.dart';

/// Opens a bottom sheet letting the user pick a PDF from the local library
/// or import a new one from device storage.
Future<PdfDocumentItem?> showPdfPickerSheet(
  BuildContext context,
  AppController controller, {
  String title = 'اختر ملف PDF',
}) {
  return showModalBottomSheet<PdfDocumentItem>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) {
      final docs = controller.allDocuments;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final picked = await FilePicker.pickFile(
                          type: FileType.custom,
                          allowedExtensions: const ['pdf'],
                        );
                        if (picked != null && picked.path != null) {
                          final imported = await controller.importPdfFromPath(
                            picked.path!,
                            preferredName: picked.name,
                          );
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop(imported);
                          }
                        }
                      },
                      icon: const Icon(Icons.folder_open_rounded, size: 18),
                      label: const Text('من الجهاز'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (docs.isEmpty)
                const Expanded(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'لا توجد ملفات في المكتبة بعد.\nاستورد ملفاً من جهازك أو أنشئ مستنداً جديداً.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final doc = docs[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              ctx,
                            ).colorScheme.primary.withValues(alpha: 0.12),
                            child: Icon(
                              Icons.picture_as_pdf_rounded,
                              color: Theme.of(ctx).colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            doc.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${doc.formattedSize} • ${doc.formattedDate}',
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                          trailing: const Icon(Icons.chevron_left_rounded),
                          onTap: () => Navigator.of(ctx).pop(doc),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      );
    },
  );
}

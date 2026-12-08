import 'dart:convert';
import 'dart:typed_data';

import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';
import 'package:material_ui/material_ui.dart';

class CertificationDraftMedia {
  const CertificationDraftMedia({
    required this.label,
    required this.fileName,
    required this.mimeType,
    required this.base64,
  });

  final String label;
  final String fileName;
  final String mimeType;
  final String base64;

  bool get isImage => mimeType.toLowerCase().startsWith('image/');
}

class CertificationDraftMediaList extends StatelessWidget {
  const CertificationDraftMediaList({required this.media, super.key});

  final List<CertificationDraftMedia> media;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Photos and attachments',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      ...media.map(
        (item) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            item.isImage ? Icons.image_outlined : Icons.attach_file,
            color: AppTheme.primary,
          ),
          title: Text(item.label),
          subtitle: Text(
            item.fileName.isEmpty ? 'Saved attachment' : item.fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: TextButton(
            onPressed: () => showCertificationDraftMedia(context, item),
            child: const Text('View'),
          ),
        ),
      ),
    ],
  );
}

Future<void> showCertificationDraftMedia(
  BuildContext context,
  CertificationDraftMedia media,
) => showCustomBottomSheet<void>(
  context: context,
  child: _CertificationDraftMediaSheet(media: media),
);

class _CertificationDraftMediaSheet extends StatelessWidget {
  const _CertificationDraftMediaSheet({required this.media});

  final CertificationDraftMedia media;

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes(media.base64);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              media.label,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              media.fileName,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 20),
            if (media.isImage && bytes != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 460),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              )
            else
              const _DocumentPreviewUnavailable(),
          ],
        ),
      ),
    );
  }

  Uint8List? _bytes(String value) {
    try {
      return base64Decode(value);
    } catch (_) {
      return null;
    }
  }
}

class _DocumentPreviewUnavailable extends StatelessWidget {
  const _DocumentPreviewUnavailable();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 36),
    child: Column(
      children: [
        Icon(Icons.description_outlined, size: 52, color: AppTheme.primary),
        SizedBox(height: 12),
        Text('This document is saved on this device.'),
        SizedBox(height: 4),
        Text(
          'Image attachments open as a preview.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      ],
    ),
  );
}

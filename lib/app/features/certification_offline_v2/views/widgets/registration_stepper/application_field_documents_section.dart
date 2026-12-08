import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/reference_option.dart';
import 'package:copramis_tool/app/shared/widgets/forms/document_upload_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/shake_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Operation document fields configured by Certification Service.
class ApplicationFieldDocumentsSection extends StatelessWidget {
  const ApplicationFieldDocumentsSection({
    super.key,
    required this.fields,
    required this.files,
    required this.onChanged,
    this.showErrors = false,
  });

  final List<RegistrationReferenceOption> fields;
  final Map<String, FileUploadResult?> files;
  final ValueChanged<Map<String, FileUploadResult?>> onChanged;
  final bool showErrors;

  @override
  Widget build(BuildContext context) {
    if (fields.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Operation documents',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Attach the documents configured for the selected operation.',
          style: TextStyle(fontSize: 13, color: Colors.black54),
        ),
        const SizedBox(height: 14),
        for (final field in fields) ...[
          ShakeWidget(
            errorText:
                showErrors &&
                    field.data['isRequired'] == true &&
                    files[field.id] == null
                ? 'Attach the required document.'
                : null,
            child: DocumentUploadField(
              key: ValueKey(field.id),
              labelText: field.label,
              required: field.data['isRequired'] == true,
              initialFile: files[field.id],
              onFileChanged: (file) => onChanged({...files, field.id: file}),
            ),
          ),
          if (showErrors &&
              field.data['isRequired'] == true &&
              files[field.id] == null)
            const Padding(
              padding: EdgeInsets.only(top: 6, left: 16),
              child: Text(
                'Attach the required document.',
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

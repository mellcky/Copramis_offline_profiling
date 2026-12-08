import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/party_document_requirement.dart';
import 'package:copramis_tool/app/shared/widgets/forms/document_upload_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/shake_widget.dart';
import 'package:material_ui/material_ui.dart';

class PartyDocumentsSection extends StatelessWidget {
  const PartyDocumentsSection({
    super.key,
    required this.requirements,
    required this.files,
    required this.onChanged,
    this.showErrors = false,
  });

  final List<PartyDocumentRequirement> requirements;
  final Map<String, FileUploadResult?> files;
  final ValueChanged<Map<String, FileUploadResult?>> onChanged;
  final bool showErrors;

  @override
  Widget build(BuildContext context) {
    if (requirements.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text(
          'Supporting documents',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          textAlign: TextAlign.center,
          
        ),
        const SizedBox(height: 8),
        const Text(
          'Attach the documents required for this  company profile.',
          style: TextStyle(fontSize: 13, color: Colors.black54),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        for (final requirement in requirements) ...[
          ShakeWidget(
            errorText:
                showErrors &&
                    requirement.required &&
                    files[requirement.code] == null
                ? 'Attach the required document.'
                : null,
            child: DocumentUploadField(
              key: ValueKey(requirement.code),
              labelText: requirement.name,
              helpText: requirement.description,
              required: requirement.required,
              initialFile: files[requirement.code],
              onFileChanged: (file) {
                final changed = {...files, requirement.code: file};
                onChanged(changed);
              },
            ),
          ),
          if (showErrors &&
              requirement.required &&
              files[requirement.code] == null)
            const Padding(
              padding: EdgeInsets.only(top: 6, left: 16),
              child: Text(
                'Attach the required document.',
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

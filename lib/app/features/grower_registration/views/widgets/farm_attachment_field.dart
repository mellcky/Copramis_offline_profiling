/// Farm Attachment Field Widget
/// Dropdown for attachment type + file attachment using file_picker
library;

import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:copramis_tool/app/shared/widgets/forms/standard_dropdown_menu.dart';
import '../../../../core/themes/app_theme.dart';
import '../../models/farm_dropdown_options.dart';

/// Farm attachment: type selector + file picker + preview
class FarmAttachmentField extends StatefulWidget {
  final String? attachmentFileName;
  final String? selectedAttachmentType;
  final ValueChanged<String?> onAttachmentTypeChanged;
  final ValueChanged<FarmAttachmentResult?> onFileChanged;

  const FarmAttachmentField({
    required this.attachmentFileName,
    required this.selectedAttachmentType,
    required this.onAttachmentTypeChanged,
    required this.onFileChanged,
    super.key,
  });

  @override
  State<FarmAttachmentField> createState() => _FarmAttachmentFieldState();
}

class _FarmAttachmentFieldState extends State<FarmAttachmentField> {
  File? _pickedFile;
  bool _isPicking = false;

  Future<void> _pickFile() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'xlsx', 'xls'],
      );
      if (result != null && result.files.isNotEmpty && mounted) {
        final file = File(result.files.first.path!);
        final bytes = await file.readAsBytes();
        final base64Content = base64Encode(bytes);
        setState(() => _pickedFile = file);
        widget.onFileChanged(
          FarmAttachmentResult(
            file: file,
            fileName: result.files.first.name,
            base64Content: base64Content,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _removeFile() {
    setState(() => _pickedFile = null);
    widget.onFileChanged(null);
  }

  String get _displayName {
    if (_pickedFile != null) {
      return _pickedFile!.path.split(Platform.pathSeparator).last;
    }
    return widget.attachmentFileName ?? '';
  }

  bool get _hasFile => _pickedFile != null || widget.attachmentFileName != null;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StandardDropdownMenu(
          label: 'Attachment Type',
          hintText: 'Select Attachment Type',
          initialSelection: widget.selectedAttachmentType,
          options: FarmDropdownOptions.attachmentTypes,
          onSelected: widget.onAttachmentTypeChanged,
        ),
        if (widget.selectedAttachmentType != null) ...[
          const SizedBox(height: 12),
          _hasFile ? _buildFilePreview() : _buildPickButton(),
        ],
      ],
    );
  }

  Widget _buildPickButton() {
    return InkWell(
      onTap: _isPicking ? null : _pickFile,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_upload_outlined, color: AppTheme.primary),
            const SizedBox(width: 10),
            Text(
              _isPicking ? 'Picking...' : 'Attach Farm Document',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: AppTheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilePreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, size: 20, color: Colors.green.shade700),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _displayName,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade800),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            onPressed: _removeFile,
            icon: Icon(Icons.close, size: 20, color: Colors.grey.shade600),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

/// Result from farm attachment picker
class FarmAttachmentResult {
  final File file;
  final String fileName;
  final String base64Content;

  const FarmAttachmentResult({
    required this.file,
    required this.fileName,
    required this.base64Content,
  });
}

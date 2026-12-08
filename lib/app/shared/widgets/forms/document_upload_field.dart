/// Document Upload Field Widget
/// Reusable document upload field with base64 conversion
library;

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/utils/validators/file_size_validator.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';

enum _DocumentSource { camera, gallery, file }

class _DocumentSourceSheet extends StatelessWidget {
  const _DocumentSourceSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add document',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Choose a source',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            _SourceTile(
              icon: Icons.photo_camera_outlined,
              title: 'Take picture',
              subtitle: 'Use camera',
              onTap: () => Navigator.of(context).pop(_DocumentSource.camera),
            ),
            const SizedBox(height: 8),
            _SourceTile(
              icon: Icons.photo_library_outlined,
              title: 'Import from gallery',
              subtitle: 'Choose an image',
              onTap: () => Navigator.of(context).pop(_DocumentSource.gallery),
            ),
            const SizedBox(height: 8),
            _SourceTile(
              icon: Icons.folder_open_outlined,
              title: 'Choose file',
              subtitle: 'PDF, image, or document',
              onTap: () => Navigator.of(context).pop(_DocumentSource.file),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SourceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppTheme.primary, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}

/// Document upload field with file picker and base64 conversion
class DocumentUploadField extends StatefulWidget {
  final String labelText;
  final String? helpText;
  final List<String>? allowedExtensions;
  final int? maxFileSizeBytes;
  final FileUploadResult? initialFile;
  final ValueChanged<FileUploadResult?> onFileChanged;
  final bool required;

  const DocumentUploadField({
    super.key,
    required this.labelText,
    this.helpText,
    this.allowedExtensions,
    this.maxFileSizeBytes,
    this.initialFile,
    required this.onFileChanged,
    this.required = false,
  });

  @override
  State<DocumentUploadField> createState() => _DocumentUploadFieldState();
}

class _DocumentUploadFieldState extends State<DocumentUploadField> {
  FileUploadResult? _uploadedFile;
  bool _isUploading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _uploadedFile = widget.initialFile;
  }

  Future<void> _chooseSource() async {
    if (_isUploading) return;

    final source = await showCustomBottomSheet<_DocumentSource>(
      context: context,
      child: const _DocumentSourceSheet(),
    );
    if (source == null) return;

    switch (source) {
      case _DocumentSource.camera:
        await _pickImage(ImageSource.camera);
        break;
      case _DocumentSource.gallery:
        await _pickImage(ImageSource.gallery);
        break;
      case _DocumentSource.file:
        await _pickFile();
        break;
    }
  }

  Future<void> _pickFile() async {
    if (_isUploading) return;

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    // Enforce 3.5 MB cap — respect the caller's limit when it is stricter.
    final effectiveMax = widget.maxFileSizeBytes != null
        ? widget.maxFileSizeBytes! < kMaxFileSizeBytes
              ? widget.maxFileSizeBytes!
              : kMaxFileSizeBytes
        : kMaxFileSizeBytes;

    try {
      final result = await FileUploadService.pickAndConvertFile(
        allowedExtensions: widget.allowedExtensions,
        maxFileSizeBytes: effectiveMax,
      );

      if (result != null && mounted) {
        // Belt-and-suspenders: validate the returned size explicitly.
        final sizeError = validateFileSize(
          result.fileSize,
          maxBytes: effectiveMax,
        );
        if (sizeError != null) {
          setState(() => _errorMessage = sizeError);
          return;
        }
        setState(() => _uploadedFile = result);
        widget.onFileChanged(result);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isUploading) return;

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (image == null) return;
      if (!_allowsImageName(image.name)) {
        throw Exception('Selected image type is not accepted for this field');
      }

      final file = File(image.path);
      final bytes = await file.readAsBytes();
      final sizeError = validateFileSize(
        bytes.lengthInBytes,
        maxBytes: _effectiveMaxFileSize,
      );
      if (sizeError != null) {
        if (mounted) setState(() => _errorMessage = sizeError);
        return;
      }

      final result = FileUploadResult(
        file: file,
        fileName: image.name,
        base64String: base64Encode(bytes),
        mimeType: _imageMimeType(image.name),
        fileSize: bytes.lengthInBytes,
      );

      if (!mounted) return;
      setState(() => _uploadedFile = result);
      widget.onFileChanged(result);
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _removeFile() {
    setState(() {
      _uploadedFile = null;
      _errorMessage = null;
    });
    widget.onFileChanged(null);
  }

  Future<void> _openFile() async {
    if (_uploadedFile == null) return;

    try {
      final result = await OpenFile.open(_uploadedFile!.file.path);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cannot open file: ${result.message}'),
            backgroundColor: AppTheme.warning,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening file: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        Text(
          '${widget.labelText}${widget.required ? " *" : ""}',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),

        // Upload area or file preview
        _uploadedFile == null ? _buildUploadButton() : _buildFilePreview(),

        // Help text
        if (widget.helpText != null) ...[
          const SizedBox(height: 6),
          Text(
            widget.helpText!,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],

        // File requirements — always show the effective max size
        if (widget.allowedExtensions != null ||
            widget.maxFileSizeBytes != null ||
            true) ...[
          const SizedBox(height: 6),
          Text(
            _buildRequirementsText(),
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade500,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],

        // Error message
        if (_errorMessage != null) ...[
          const SizedBox(height: 6),
          Text(
            _errorMessage!,
            style: const TextStyle(fontSize: 12, color: AppTheme.error),
          ),
        ],
      ],
    );
  }

  Widget _buildUploadButton() {
    return InkWell(
      onTap: _isUploading ? null : _chooseSource,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        decoration: BoxDecoration(
          color: _isUploading ? Colors.grey.shade100 : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _errorMessage != null
                ? AppTheme.error.withValues(alpha: 0.5)
                : Colors.grey.shade300,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.cloud_upload_outlined,
              color: _isUploading ? Colors.grey.shade400 : AppTheme.primary,
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(
              _isUploading ? 'Preparing document...' : 'Add document',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: _isUploading ? Colors.grey.shade500 : AppTheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Camera, gallery, or file',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilePreview() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.success.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          // File type icon
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_getFileIcon(), color: AppTheme.success, size: 24),
          ),
          const SizedBox(width: 12),

          // File info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _uploadedFile!.fileName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  FileUploadService.formatFileSize(_uploadedFile!.fileSize),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),

          // Action buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Open file button — disabled when we only have base64 (no local path)
              if (_uploadedFile!.file.path.isNotEmpty)
                IconButton(
                  onPressed: _openFile,
                  icon: const Icon(Icons.open_in_new),
                  color: AppTheme.primary,
                  iconSize: 20,
                  tooltip: 'Open file',
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                ),
              const SizedBox(width: 4),
              // Remove file button
              IconButton(
                onPressed: _removeFile,
                icon: const Icon(Icons.close),
                color: AppTheme.error,
                iconSize: 20,
                tooltip: 'Remove file',
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _getFileIcon() {
    final extension = _uploadedFile!.fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

  int get _effectiveMaxFileSize => widget.maxFileSizeBytes != null
      ? widget.maxFileSizeBytes! < kMaxFileSizeBytes
            ? widget.maxFileSizeBytes!
            : kMaxFileSizeBytes
      : kMaxFileSizeBytes;

  bool _allowsImageName(String fileName) {
    final allowed = widget.allowedExtensions;
    if (allowed == null || allowed.isEmpty) return true;
    return FileUploadService.isValidExtension(fileName, allowed);
  }

  String _imageMimeType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }

  String _buildRequirementsText() {
    final parts = <String>[];

    if (widget.allowedExtensions != null &&
        widget.allowedExtensions!.isNotEmpty) {
      parts.add('Accepted: ${widget.allowedExtensions!.join(", ")}');
    }

    // Always show the effective max size (capped at 3.5 MB).
    final effectiveMax = widget.maxFileSizeBytes != null
        ? widget.maxFileSizeBytes! < kMaxFileSizeBytes
              ? widget.maxFileSizeBytes!
              : kMaxFileSizeBytes
        : kMaxFileSizeBytes;
    final maxSizeMb = (effectiveMax / (1024 * 1024)).toStringAsFixed(1);
    parts.add('Max size: $maxSizeMb MB');

    return parts.join(' • ');
  }
}

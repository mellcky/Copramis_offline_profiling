/// Farmer Photo Capture Field
/// Modern camera capture widget for taking farmer/grower photos.
/// Converts captured image to base64 for local storage.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/utils/validators/file_size_validator.dart';
import 'package:copramis_tool/app/shared/widgets/forms/grower_camera_screen.dart';

class FarmerPhotoCaptureField extends StatefulWidget {
  final String labelText;
  final String? helpText;
  final bool required;
  final FileUploadResult? initialFile;
  final ValueChanged<FileUploadResult?> onFileChanged;

  const FarmerPhotoCaptureField({
    super.key,
    required this.labelText,
    this.helpText,
    this.required = false,
    this.initialFile,
    required this.onFileChanged,
  });

  @override
  State<FarmerPhotoCaptureField> createState() =>
      _FarmerPhotoCaptureFieldState();

  /// Returns true when the field name/description suggests a camera capture.
  static bool isCameraField(String name, String? description) {
    final combined =
        '${name.toLowerCase()} ${(description ?? '').toLowerCase()}';
    const keywords = [
      'picture',
      'photo',
      'image',
      'selfie',
      'portrait',
      'farmer',
      'grower',
      'take',
      'upload',
    ];
    return keywords.any((kw) => combined.contains(kw));
  }
}

class _FarmerPhotoCaptureFieldState extends State<FarmerPhotoCaptureField> {
  FileUploadResult? _captured;
  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _captured = widget.initialFile;
  }

  @override
  void didUpdateWidget(covariant FarmerPhotoCaptureField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // When the parent loads edit data asynchronously, initialFile arrives
    // after initState. Accept it as long as the user hasn't taken a new photo.
    if (_captured == null && widget.initialFile != null) {
      setState(() => _captured = widget.initialFile);
    }
  }

  /// Shows a bottom sheet letting the user choose camera or gallery.
  Future<void> _showSourceBottomSheet() async {
    if (_isProcessing) return;
    final source = await showModalBottomSheet<_PhotoSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Select Photo Source',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: AppTheme.primary,
                  ),
                ),
                title: const Text(
                  'Take Photo',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Open camera'),
                onTap: () => Navigator.pop(ctx, _PhotoSource.camera),
              ),
              ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.photo_library_rounded,
                    color: Colors.green,
                  ),
                ),
                title: const Text(
                  'Choose from Gallery',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Browse your photo library'),
                onTap: () => Navigator.pop(ctx, _PhotoSource.gallery),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    if (source == _PhotoSource.camera) {
      await _openCamera();
    } else {
      await _pickFromGallery();
    }
  }

  Future<void> _openCamera() async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });
    try {
      final result = await Navigator.push<FileUploadResult>(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const GrowerCameraScreen(),
        ),
      );
      if (result != null && mounted) {
        final sizeError = validateFileSize(result.fileSize);
        if (sizeError != null) {
          setState(() => _errorMessage = sizeError);
          return;
        }
        setState(() => _captured = result);
        widget.onFileChanged(result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Camera error: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });
    try {
      final xfile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (xfile == null || !mounted) return;
      final file = File(xfile.path);
      final bytes = await file.readAsBytes();
      final result = FileUploadResult(
        file: file,
        fileName: xfile.name,
        base64String: base64Encode(bytes),
        mimeType: 'image/jpeg',
        fileSize: bytes.lengthInBytes,
      );
      final sizeError = validateFileSize(result.fileSize);
      if (sizeError != null) {
        setState(() => _errorMessage = sizeError);
        return;
      }
      setState(() => _captured = result);
      widget.onFileChanged(result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gallery error: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _clear() {
    setState(() {
      _captured = null;
      _errorMessage = null;
    });
    widget.onFileChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final label = '${widget.labelText}${widget.required ? " *" : ""}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _captured != null
              ? _PreviewCard(
                  key: const ValueKey('preview'),
                  filePath: _captured!.file.path,
                  base64String: _captured!.base64String,
                  fileName: _captured!.fileName,
                  fileSize: _captured!.fileSize,
                  onRetake: _isProcessing ? null : _showSourceBottomSheet,
                  onClear: _isProcessing ? null : _clear,
                )
              : _CaptureButton(
                  key: const ValueKey('capture'),
                  isProcessing: _isProcessing,
                  onTap: _showSourceBottomSheet,
                ),
        ),
        if (widget.helpText != null) ...[],
        if (_errorMessage != null) ...[
          const SizedBox(height: 6),
          Text(
            _errorMessage!,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.error,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ],
    );
  }
}

// ── Capture Button ────────────────────────────────────────────────────────────

class _CaptureButton extends StatelessWidget {
  final bool isProcessing;
  final VoidCallback onTap;

  const _CaptureButton({
    super.key,
    required this.isProcessing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isProcessing ? null : onTap,
      child: Container(
        width: double.infinity,
        height: 160,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: isProcessing
            ? const Center(
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppTheme.primary,
                  ),
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 32,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tap to add photo',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Camera or choose from gallery',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
      ),
    );
  }
}

// ── Preview Card ──────────────────────────────────────────────────────────────

class _PreviewCard extends StatefulWidget {
  final String filePath;
  final String base64String;
  final String fileName;
  final int fileSize;
  final VoidCallback? onRetake;
  final VoidCallback? onClear;

  const _PreviewCard({
    super.key,
    required this.filePath,
    required this.base64String,
    required this.fileName,
    required this.fileSize,
    this.onRetake,
    this.onClear,
  });

  @override
  State<_PreviewCard> createState() => _PreviewCardState();
}

class _PreviewCardState extends State<_PreviewCard>
    with AutomaticKeepAliveClientMixin {
  /// Cache decoded bytes so parent rebuilds (e.g. checkbox toggle) don't
  /// re-decode the entire base64 string and cause a visible flicker.
  Uint8List? _cachedBytes;
  String? _cachedSource;

  @override
  bool get wantKeepAlive => true;

  String get _readableSize {
    if (widget.fileSize < 1024) return '${widget.fileSize} B';
    if (widget.fileSize < 1024 * 1024) {
      return '${(widget.fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(widget.fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Widget _base64ImageOrPlaceholder() {
    final raw = widget.base64String.contains(',')
        ? widget.base64String.split(',').last
        : widget.base64String;
    if (raw.isNotEmpty) {
      // Only decode when the source actually changes.
      if (_cachedBytes == null || _cachedSource != raw) {
        try {
          _cachedBytes = base64Decode(raw);
          _cachedSource = raw;
        } catch (_) {
          _cachedBytes = null;
          _cachedSource = null;
        }
      }
      if (_cachedBytes != null) {
        return Image.memory(
          _cachedBytes!,
          width: double.infinity,
          height: 200,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(),
        );
      }
    }
    // Last resort: try loading from file path
    if (widget.filePath.isNotEmpty) {
      return Image.file(
        File(widget.filePath),
        width: double.infinity,
        height: 200,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
    height: 200,
    color: Colors.grey.shade100,
    child: const Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context); // required by AutomaticKeepAliveClientMixin
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          // Photo preview — prefer base64 (always reliable); fall back to file
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: _base64ImageOrPlaceholder(),
          ),
          // Info row + actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.success,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.fileName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _readableSize,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Retake/Change button
                TextButton.icon(
                  onPressed: widget.onRetake,
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Change'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Clear button
                IconButton(
                  onPressed: widget.onClear,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  color: Colors.grey.shade500,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  tooltip: 'Remove photo',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Internal helpers ──────────────────────────────────────────────────────────

enum _PhotoSource { camera, gallery }

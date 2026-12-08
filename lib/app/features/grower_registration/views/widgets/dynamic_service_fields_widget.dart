import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/document_upload_field.dart';
import 'package:copramis_tool/app/core/models/sync/sync_models.dart';
import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/core/utils/validators/required_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/email_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/phone_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/numeric_validator.dart';
import 'package:copramis_tool/app/shared/widgets/forms/standard_dropdown_menu.dart';
import 'package:copramis_tool/app/shared/widgets/forms/farmer_photo_capture_field.dart';
import 'package:copramis_tool/app/core/utils/validators/file_size_validator.dart';
import 'package:copramis_tool/app/shared/services/location_service.dart';
import '../../providers/registration_data_providers.dart';
import 'location_selector_widget.dart';

/// Dynamic service fields renderer
/// Renders form fields based on RequiredFieldModel from SQLite
class DynamicServiceFields extends ConsumerStatefulWidget {
  final Map<String, dynamic> fieldValues;
  final Function(String fieldId, dynamic value) onFieldChanged;

  const DynamicServiceFields({
    super.key,
    required this.fieldValues,
    required this.onFieldChanged,
  });

  @override
  ConsumerState<DynamicServiceFields> createState() =>
      _DynamicServiceFieldsState();
}

class _DynamicServiceFieldsState extends ConsumerState<DynamicServiceFields> {
  final Map<String, TextEditingController> _controllers = {};

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Returns a controller for the field, creating it if needed.
  /// When [fieldValues] changes (e.g. switching to a different grower in edit
  /// mode), the controller is updated so the text field reflects the new value.
  TextEditingController _getController(String fieldId, String? currentValue) {
    if (!_controllers.containsKey(fieldId)) {
      _controllers[fieldId] = TextEditingController(text: currentValue ?? '');
    } else {
      // Sync the controller's text if the upstream value has changed (e.g. a
      // different grower was loaded into the providers).
      // MUST defer via addPostFrameCallback — setting ctrl.text during build
      // triggers notifyListeners() → FormState.setState() during build → crash.
      final ctrl = _controllers[fieldId]!;
      final desired = currentValue ?? '';
      if (ctrl.text != desired) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ctrl.text = desired;
          ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length);
        });
      }
    }
    return _controllers[fieldId]!;
  }

  @override
  Widget build(BuildContext context) {
    final fieldsAsync = ref.watch(serviceFieldsProvider);

    return fieldsAsync.when(
      data: (fields) {
        if (fields.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.info.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.info.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: AppTheme.info, size: 20),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'No additional fields required for this service.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: fields.map((field) => _buildField(field)).toList(),
        );
      },
      loading: () => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Loading service fields...'),
          ],
        ),
      ),
      error: (error, stack) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppTheme.error, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Error loading fields: $error',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(RequiredFieldModel field) {
    final fieldId = field.serverId;
    final currentValue = widget.fieldValues[fieldId];

    Widget fieldWidget;

    switch (field.fieldType.toUpperCase()) {
      case 'TEXT':
        fieldWidget = CustomTextField(
          controller: _getController(fieldId, currentValue?.toString()),
          labelText: '${field.name}${field.required ? " *" : ""}',
          hintText: field.placeholder ?? 'Enter ${field.name.toLowerCase()}',
          onChanged: (value) => widget.onFieldChanged(fieldId, value),
          validator: field.required
              ? (v) => validateRequired(v, label: field.name)
              : null,
        );
        break;

      case 'TEXTAREA':
        fieldWidget = CustomTextField(
          controller: _getController(fieldId, currentValue?.toString()),
          labelText: '${field.name}${field.required ? " *" : ""}',
          hintText: field.placeholder ?? 'Enter ${field.name.toLowerCase()}',
          maxLines: 4,
          onChanged: (value) => widget.onFieldChanged(fieldId, value),
          validator: field.required
              ? (v) => validateRequired(v, label: field.name)
              : null,
        );
        break;

      case 'NUMBER':
        fieldWidget = CustomTextField(
          controller: _getController(fieldId, currentValue?.toString()),
          labelText: '${field.name}${field.required ? " *" : ""}',
          hintText: field.placeholder ?? 'Enter ${field.name.toLowerCase()}',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          // Keep raw text while the user edits so "2" is not rewritten to
          // "2.0" by state/controller synchronization on the next rebuild.
          onChanged: (value) => widget.onFieldChanged(fieldId, value),
          validator: (v) =>
              validateNumeric(v, label: field.name, required: field.required),
        );
        break;

      case 'EMAIL':
        fieldWidget = CustomTextField(
          controller: _getController(fieldId, currentValue?.toString()),
          labelText: '${field.name}${field.required ? " *" : ""}',
          hintText: field.placeholder ?? 'Enter email address',
          keyboardType: TextInputType.emailAddress,
          onChanged: (value) => widget.onFieldChanged(fieldId, value),
          validator: (v) => validateEmail(v, required: field.required),
        );
        break;

      case 'PHONE':
        fieldWidget = CustomTextField(
          controller: _getController(fieldId, currentValue?.toString()),
          labelText: '${field.name}${field.required ? " *" : ""}',
          hintText: field.placeholder ?? 'Enter phone number',
          keyboardType: TextInputType.phone,
          onChanged: (value) => widget.onFieldChanged(fieldId, value),
          validator: (v) => validatePhone(v, required: field.required),
        );
        break;

      case 'DROPDOWN':
      case 'SELECT':
        final dropdownOptions = field.optionsMapList
            .map((o) => DropdownOption(value: o['value']!, label: o['label']!))
            .toList();
        fieldWidget = StandardDropdownMenu(
          label: '${field.name}${field.required ? " *" : ""}',
          hintText: field.placeholder ?? 'Select ${field.name.toLowerCase()}',
          initialSelection: currentValue?.toString(),
          options: dropdownOptions,
          onSelected: (value) => widget.onFieldChanged(fieldId, value),
        );
        break;

      case 'CHECKBOX':
      case 'BOOLEAN':
        fieldWidget = CheckboxListTile(
          title: Text('${field.name}${field.required ? " *" : ""}'),
          subtitle: field.description != null ? Text(field.description!) : null,
          value: currentValue == true || currentValue == 'true',
          onChanged: (value) => widget.onFieldChanged(fieldId, value ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        );
        break;

      case 'DATE':
        fieldWidget = GestureDetector(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime(1900),
              lastDate: DateTime(2100),
            );
            if (date != null) {
              final dateStr =
                  '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
              _getController(fieldId, dateStr).text = dateStr;
              widget.onFieldChanged(fieldId, dateStr);
            }
          },
          child: AbsorbPointer(
            child: CustomTextField(
              controller: _getController(fieldId, currentValue?.toString()),
              labelText: '${field.name}${field.required ? " *" : ""}',
              hintText: field.placeholder ?? 'Select date',
              enabled: false,
            ),
          ),
        );
        break;

      case 'GPS':
      case 'GPS_LOCATION':
      case 'GEOLOCATION':
      case 'COORDINATES':
      case 'POINT':
        fieldWidget = _GpsDynamicField(
          label: field.name,
          required: field.required,
          initialValue: currentValue?.toString(),
          onChanged: (value) => widget.onFieldChanged(fieldId, value),
        );
        break;

      case 'LOCATION':
        fieldWidget = _AdministrativeLocationDynamicField(
          label: field.name,
          required: field.required,
          initialValue: currentValue?.toString(),
          onChanged: (value) => widget.onFieldChanged(fieldId, value),
        );
        break;

      case 'DOCUMENT':
      case 'FILE':
        // If the field is about taking a farmer/grower photo → open camera
        if (FarmerPhotoCaptureField.isCameraField(
          field.name,
          field.description,
        )) {
          FileUploadResult? currentPhoto;
          if (currentValue is Map) {
            // Full JSON stored by _convertDynamicFieldsToDbList
            currentPhoto = FileUploadResult.fromJson(<String, dynamic>{
              ...Map<String, dynamic>.from(currentValue),
              'filePath': (currentValue['filePath'] as String?) ?? '',
            });
          } else if (currentValue is String &&
              currentValue.isNotEmpty &&
              !currentValue.startsWith('{')) {
            // Raw base64 string from DB (legacy or API-style storage)
            currentPhoto = FileUploadResult(
              file: File(''),
              fileName: 'farmer_photo.jpg',
              base64String: currentValue,
              mimeType: 'image/jpeg',
              fileSize: (currentValue.length * 3) ~/ 4,
            );
          }
          fieldWidget = FarmerPhotoCaptureField(
            // Key on the base64 hash so switching growers forces rebuild
            key: ValueKey(
              'photo_$fieldId${currentPhoto?.base64String.length ?? 0}',
            ),
            labelText: field.name,
            helpText: field.description,
            required: field.required,
            initialFile: currentPhoto,
            onFileChanged: (result) {
              widget.onFieldChanged(fieldId, result?.toJson());
            },
          );
          break;
        }

        // Otherwise → regular document upload
        // Parse accepted formats from field options
        final acceptedFormats = field.optionsList.isNotEmpty
            ? field.optionsList
            : ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'];

        // Reconstruct FileUploadResult from stored Map (edit mode).
        // The Map was saved via FileUploadResult.toJson() but file.path may
        // no longer be valid; we use an empty path and rely on fileName +
        // base64 for display.
        FileUploadResult? currentFile;
        if (currentValue is Map) {
          currentFile = FileUploadResult.fromJson(<String, dynamic>{
            ...Map<String, dynamic>.from(currentValue),
            'filePath': (currentValue['filePath'] as String?) ?? '',
          });
        }

        fieldWidget = DocumentUploadField(
          labelText: field.name,
          helpText: field.description,
          allowedExtensions: acceptedFormats,
          maxFileSizeBytes: kMaxFileSizeBytes, // enforces 3.5 MB cap
          initialFile: currentFile,
          required: field.required,
          onFileChanged: (result) {
            // Store the entire FileUploadResult as a map
            // This includes base64, fileName, mimeType, fileSize
            widget.onFieldChanged(fieldId, result?.toJson());
          },
        );
        break;

      default:
        // Fallback to text field
        fieldWidget = CustomTextField(
          controller: _getController(fieldId, currentValue?.toString()),
          labelText: '${field.name}${field.required ? " *" : ""}',
          hintText: field.placeholder ?? 'Enter ${field.name.toLowerCase()}',
          onChanged: (value) => widget.onFieldChanged(fieldId, value),
        );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          fieldWidget,
          if (field.description != null && field.fieldType != 'CHECKBOX')
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 16),
              child: Text(
                field.description!,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ),
        ],
      ),
    );
  }
}

class _AdministrativeLocationDynamicField extends ConsumerStatefulWidget {
  final String label;
  final bool required;
  final String? initialValue;
  final ValueChanged<String?> onChanged;

  const _AdministrativeLocationDynamicField({
    required this.label,
    required this.required,
    required this.initialValue,
    required this.onChanged,
  });

  @override
  ConsumerState<_AdministrativeLocationDynamicField> createState() =>
      _AdministrativeLocationDynamicFieldState();
}

class _AdministrativeLocationDynamicFieldState
    extends ConsumerState<_AdministrativeLocationDynamicField> {
  String? _wardId;
  String? _villageId;

  @override
  void initState() {
    super.initState();
    _villageId = _legacyVillageId(widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant _AdministrativeLocationDynamicField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue) {
      _villageId = _legacyVillageId(widget.initialValue);
      _wardId = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedVillageAsync = ref.watch(
      dynamicLocationVillageProvider(widget.initialValue),
    );
    final savedVillage = savedVillageAsync.value;
    final selectedVillageId = _villageId ?? savedVillage?.serverId;
    final resolvedWardId = savedVillage?.wardId;

    return FormField<String>(
      key: ValueKey('dynamic_location_${widget.label}_$selectedVillageId'),
      initialValue: selectedVillageId,
      validator: widget.required
          ? (value) => value == null || value.isEmpty
                ? 'Select ${widget.label.toLowerCase()}'
                : null
          : null,
      builder: (fieldState) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.label}${widget.required ? " *" : ""}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            LocationSelector(
              selectedWardId: _wardId ?? resolvedWardId,
              selectedVillageId: fieldState.value ?? selectedVillageId,
              isRequired: widget.required,
              wardLabel: 'Ward',
              villageLabel: 'Village',
              villageError: fieldState.errorText,
              onWardChanged: (wardId, _) {
                setState(() {
                  _wardId = wardId;
                  _villageId = null;
                });
                fieldState.didChange(null);
                widget.onChanged(null);
              },
              onVillageChanged: (villageId, _) {
                setState(() => _villageId = villageId);
                fieldState.didChange(villageId);
                _storeHierarchyNames(villageId);
              },
            ),
          ],
        );
      },
    );
  }

  String? _legacyVillageId(String? value) {
    if (value == null || value.trim().isEmpty || value.contains(',')) {
      return null;
    }
    return value;
  }

  Future<void> _storeHierarchyNames(String? villageId) async {
    if (villageId == null || villageId.isEmpty) {
      widget.onChanged(null);
      return;
    }

    final repo = ref.read(localLocationRepositoryProvider);
    final hierarchyNamePath = await repo.getAdministrativeNamePath(villageId);
    if (!mounted) return;
    widget.onChanged(hierarchyNamePath ?? villageId);
  }
}

class _GpsDynamicField extends StatefulWidget {
  final String label;
  final bool required;
  final String? initialValue;
  final ValueChanged<String> onChanged;

  const _GpsDynamicField({
    required this.label,
    required this.required,
    required this.initialValue,
    required this.onChanged,
  });

  @override
  State<_GpsDynamicField> createState() => _GpsDynamicFieldState();
}

class _GpsDynamicFieldState extends State<_GpsDynamicField> {
  String? _value;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
  }

  @override
  void didUpdateWidget(covariant _GpsDynamicField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != _value) {
      _value = widget.initialValue;
    }
  }

  Future<void> _captureLocation(FormFieldState<String> fieldState) async {
    setState(() => _isCapturing = true);
    final result = await LocationService.getCurrentLocation();
    if (!mounted) return;
    setState(() => _isCapturing = false);

    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Failed to capture GPS location'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    final value =
        '[${result.latitude!.toStringAsFixed(6)}, ${result.longitude!.toStringAsFixed(6)}]';
    setState(() => _value = value);
    fieldState.didChange(value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: _value,
      validator: widget.required
          ? (value) => value == null || value.trim().isEmpty
                ? 'Capture ${widget.label.toLowerCase()}'
                : null
          : null,
      builder: (fieldState) {
        final capturedValue = fieldState.value ?? _value;
        final hasCoordinates =
            capturedValue != null && capturedValue.trim().isNotEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.label}${widget.required ? " *" : ""}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: fieldState.hasError
                      ? AppTheme.error
                      : hasCoordinates
                      ? AppTheme.primary.withValues(alpha: 0.35)
                      : Colors.grey.shade300,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      hasCoordinates
                          ? Icons.location_on_outlined
                          : Icons.my_location_outlined,
                      size: 19,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _isCapturing
                              ? 'Capturing coordinates'
                              : hasCoordinates
                              ? 'Coordinates captured'
                              : 'GPS point',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isCapturing
                              ? 'Please wait for latitude and longitude'
                              : hasCoordinates
                              ? capturedValue
                              : 'Capture location',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: hasCoordinates
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: hasCoordinates
                                ? AppTheme.textPrimary
                                : Colors.grey.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: _isCapturing
                        ? Container(
                            key: const ValueKey('gps_loading'),
                            width: 42,
                            height: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: AppTheme.primary,
                              ),
                            ),
                          )
                        : IconButton.filled(
                            key: const ValueKey('gps_action'),
                            tooltip: hasCoordinates
                                ? 'Recapture coordinates'
                                : 'Capture coordinates',
                            onPressed: () => _captureLocation(fieldState),
                            style: IconButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(
                              Icons.gps_fixed_rounded,
                              size: 18,
                            ),
                          ),
                      ),
                ],
              ),
            ),
            if (fieldState.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 16),
                child: Text(
                  fieldState.errorText!,
                  style: const TextStyle(color: AppTheme.error, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }
}

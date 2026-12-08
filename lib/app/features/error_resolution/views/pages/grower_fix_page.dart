import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/providers/sync_providers.dart';
import 'package:copramis_tool/app/core/services/navigation/error_lock_guard.dart';
import 'package:copramis_tool/app/core/repositories/local/local_repositories.dart';
import 'package:copramis_tool/app/features/dashboard/providers/dashboard_providers.dart';
import 'package:copramis_tool/app/features/error_resolution/providers/error_resolution_providers.dart';
import 'package:copramis_tool/app/features/grower_registration/views/widgets/location_selector_widget.dart';
import 'package:copramis_tool/app/shared/widgets/forms/document_upload_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/farmer_photo_capture_field.dart';
import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';

/// Single-page scrollable form to correct a grower registration that was
/// rejected by the server during push sync.
///
/// Data is loaded from the local DB via [growerDetailsProvider].  All profile
/// fields are editable; farm records are shown as read-only summary cards
/// with an optional delete action. Dynamic service-field values are also
/// editable.
///
/// Saving resets [sync_status] to PENDING and clears [error_message] so the
/// record will be retried on the next push.
class GrowerFixPage extends ConsumerStatefulWidget {
  final int registrationId;

  const GrowerFixPage({super.key, required this.registrationId});

  @override
  ConsumerState<GrowerFixPage> createState() => _GrowerFixPageState();
}

class _GrowerFixPageState extends ConsumerState<GrowerFixPage> {
  final _formKey = GlobalKey<FormState>();

  // Profile controllers
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _idNumberCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _businessNameCtrl = TextEditingController();

  // Applicant type — read-only display, drives document section label
  String _applicantType = 'INDIVIDUAL';

  // Dynamic field controllers keyed by field_id (non-camera fields only)
  final Map<String, TextEditingController> _dynamicCtrlMap = {};

  // Location state (ward + village IDs, not display names)
  String? _wardId;
  String? _villageId;

  // Document uploads for the fix form — keyed by required_document server_id
  final Map<String, FileUploadResult?> _newDocUploads = {};
  final Set<String> _replacingDocIds = {};

  bool _initialized = false;
  bool _isSaving = false;

  // Deferred rendering — heavy form is not built until the push-navigation
  // transition animation completes, preventing frame drops.
  bool _formReady = false;
  bool _routeMonitoringStarted = false;
  Animation<double>? _trackedRouteAnimation;
  void Function(AnimationStatus)? _routeAnimStatusListener;

  // ── Dirty-state tracking ─────────────────────────────────────────────────
  String _origFirstName = '';
  String _origLastName = '';
  String _origPhone = '';
  String _origIdNumber = '';
  String _origEmail = '';
  String _origAddress = '';
  String _origBusinessName = '';
  String? _origVillageId;
  final Map<String, String> _origDynamicValues = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeMonitoringStarted) return;
    _routeMonitoringStarted = true;

    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.status == AnimationStatus.completed) {
      // No transition (or already done) — allow form to build next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_formReady) setState(() => _formReady = true);
      });
    } else {
      _trackedRouteAnimation = animation;
      _routeAnimStatusListener = (status) {
        if (status == AnimationStatus.completed && mounted && !_formReady) {
          // Give the spinner one extra raster frame before building the heavy
          // form, so it visibly spins rather than appearing frozen.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_formReady) setState(() => _formReady = true);
          });
        }
      };
      animation.addStatusListener(_routeAnimStatusListener!);
    }
  }

  @override
  void dispose() {
    _trackedRouteAnimation?.removeStatusListener(_routeAnimStatusListener!);
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    _idNumberCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _businessNameCtrl.dispose();
    for (final c in _dynamicCtrlMap.values) {
      c.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Initialisation — called once when the registration data first loads
  // ---------------------------------------------------------------------------

  void _onFieldChanged() => setState(() {});

  void _initFromData(Map<String, dynamic> data) {
    if (_initialized) return;
    _firstNameCtrl.text = data['first_name'] as String? ?? '';
    _lastNameCtrl.text = data['last_name'] as String? ?? '';
    _phoneCtrl.text = data['phone_number'] as String? ?? '';
    _idNumberCtrl.text = data['id_number'] as String? ?? '';
    _emailCtrl.text = data['email'] as String? ?? '';
    _addressCtrl.text = data['address'] as String? ?? '';
    _businessNameCtrl.text = data['business_name'] as String? ?? '';
    _applicantType = (data['applicant_type'] as String? ?? 'INDIVIDUAL')
        .toUpperCase();
    _villageId = data['village_id'] as String?;
    // ward_id is now returned by _lookupVillageAndWard (via getRegistrationWithDetails)
    _wardId = data['ward_id'] as String?;

    final dynamicFields = data['dynamic_fields'] as List<dynamic>? ?? [];
    for (final field in dynamicFields) {
      final fid = field['field_id'] as String? ?? '';
      if (fid.isEmpty) continue;
      final fName = field['field_name'] as String? ?? '';
      final fType = (field['field_type'] as String? ?? 'TEXT').toUpperCase();
      // Skip file/document/camera/photo fields — not editable in fix form
      if (fType == 'FILE' ||
          fType == 'DOCUMENT' ||
          fType == 'CAMERA' ||
          fType == 'PHOTO' ||
          FarmerPhotoCaptureField.isCameraField(fName, null)) {
        continue;
      }
      _dynamicCtrlMap[fid] = TextEditingController(
        text: field['field_value'] as String? ?? '',
      );
    }

    // Snapshot original values for dirty detection
    _origFirstName = _firstNameCtrl.text;
    _origLastName = _lastNameCtrl.text;
    _origPhone = _phoneCtrl.text;
    _origIdNumber = _idNumberCtrl.text;
    _origEmail = _emailCtrl.text;
    _origAddress = _addressCtrl.text;
    _origBusinessName = _businessNameCtrl.text;
    _origVillageId = _villageId;
    for (final e in _dynamicCtrlMap.entries) {
      _origDynamicValues[e.key] = e.value.text;
    }

    // Attach listeners so _isDirty re-evaluates on every keystroke
    for (final ctrl in [
      _firstNameCtrl,
      _lastNameCtrl,
      _phoneCtrl,
      _idNumberCtrl,
      _emailCtrl,
      _addressCtrl,
      _businessNameCtrl,
    ]) {
      ctrl.addListener(_onFieldChanged);
    }
    for (final ctrl in _dynamicCtrlMap.values) {
      ctrl.addListener(_onFieldChanged);
    }

    _initialized = true;
  }

  // Returns true when the user has changed at least one field from the original
  bool get _isDirty {
    if (_firstNameCtrl.text != _origFirstName) return true;
    if (_lastNameCtrl.text != _origLastName) return true;
    if (_phoneCtrl.text != _origPhone) return true;
    if (_idNumberCtrl.text != _origIdNumber) return true;
    if (_emailCtrl.text != _origEmail) return true;
    if (_addressCtrl.text != _origAddress) return true;
    if (_businessNameCtrl.text != _origBusinessName) return true;
    if (_villageId != _origVillageId) return true;
    if (_newDocUploads.values.any((v) => v != null)) return true;
    for (final e in _dynamicCtrlMap.entries) {
      if (e.value.text != (_origDynamicValues[e.key] ?? '')) return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // Save
  // ---------------------------------------------------------------------------

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final repo = LocalRegistrationRepository();

      // 1. Build profile update payload — only include non-empty fields
      final profileData = <String, dynamic>{
        'first_name': _firstNameCtrl.text.trim(),
        'last_name': _lastNameCtrl.text.trim(),
        'phone_number': _phoneCtrl.text.trim(),
      };
      if (_idNumberCtrl.text.trim().isNotEmpty) {
        profileData['id_number'] = _idNumberCtrl.text.trim();
      }
      if (_emailCtrl.text.trim().isNotEmpty) {
        profileData['email'] = _emailCtrl.text.trim();
      }
      if (_addressCtrl.text.trim().isNotEmpty) {
        profileData['address'] = _addressCtrl.text.trim();
      }
      if (_businessNameCtrl.text.trim().isNotEmpty) {
        profileData['business_name'] = _businessNameCtrl.text.trim();
      }
      if (_villageId != null && _villageId!.isNotEmpty) {
        profileData['village_id'] = _villageId;
      }

      // 2. Persist profile changes; resets sync_status → PENDING & clears error_message
      await repo.updateRegistrationProfile(widget.registrationId, profileData);

      // 3. Persist edited dynamic field values
      final dynamicUpdates = <String, String>{
        ..._dynamicCtrlMap.map((k, v) => MapEntry(k, v.text.trim())),
      };
      if (dynamicUpdates.isNotEmpty) {
        await repo.updateDynamicFieldValues(
          widget.registrationId,
          dynamicUpdates,
        );
      }

      // 4. Save any newly uploaded / replaced documents
      for (final entry in _newDocUploads.entries) {
        final result = entry.value;
        if (result != null) {
          await repo.upsertGrowerDocument(
            widget.registrationId,
            documentTypeId: entry.key,
            fileName: result.fileName,
            base64Content: result.base64String,
            mimeType: result.mimeType,
            fileSize: result.fileSize,
          );
        }
      }

      // 5. Refresh all affected providers
      ref.invalidate(errorRegistrationsProvider);
      ref.invalidate(failedGrowersCountProvider);
      ref.invalidate(pendingCountProvider);
      ref.invalidate(registeredGrowersProvider);
      ref.invalidate(totalGrowersCountProvider);
      ref.invalidate(syncedGrowersCountProvider);
      // Force fresh DB load if this grower is ever opened again
      ref.invalidate(growerFixDetailsProvider(widget.registrationId));
      ref.invalidate(growerDetailsProvider(widget.registrationId));
      // Re-evaluate lock state — if no more errors, unlock automatically
      await ref.read(errorLockProvider.notifier).refresh();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Grower record updated. It will sync on the next push.',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: $e'),
            backgroundColor: AppColors.destructive,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    // Side-effect: initialise controllers the moment data first arrives.
    // ref.listen fires on every state transition, so it catches the
    // loading → data transition without running inside the build frame itself.
    ref.listen<AsyncValue<Map<String, dynamic>?>>(
      growerFixDetailsProvider(widget.registrationId),
      (_, next) => next.whenData((data) {
        if (data != null && !_initialized) _initFromData(data);
      }),
    );

    final dataAsync = ref.watch(
      growerFixDetailsProvider(widget.registrationId),
    );

    return dataAsync.when(
      loading: () =>
          _scaffold(child: const Center(child: CircularProgressIndicator())),
      error: (e, _) => _scaffold(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Failed to load grower data.\n$e',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
      data: (data) {
        if (data == null) {
          return _scaffold(
            child: Center(
              child: Text(
                'Grower record not found.',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              ),
            ),
          );
        }

        // Fallback for cache-hits where the provider has data before the
        // first build, so ref.listen above never fires.
        if (!_initialized) _initFromData(data);

        // Hold back the heavy form until the push-navigation transition
        // completes. This keeps the slide-in animation smooth.
        if (!_formReady) {
          return _scaffold(
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        final errorMessage = data['error_message'] as String?;
        final dynamicFields = (data['dynamic_fields'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        final docs = (data['documents'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        final requiredDocs =
            (data['required_documents'] as List<dynamic>? ?? [])
                .cast<Map<String, dynamic>>();
        final uploadedDocMap = {
          for (final d in docs) (d['document_type_id'] as String): d,
        };

        return _scaffold(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Server rejection banner ─────────────────────────────
                  if (errorMessage != null && errorMessage.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _ErrorBanner(message: errorMessage),
                  ],

                  const SizedBox(height: 24),

                  // ── Profile section ─────────────────────────────────────
                  const _SectionHeader(
                    icon: Icons.person_outline,
                    title: 'Profile Information',
                  ),
                  const SizedBox(height: 10),
                  // Applicant type badge
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          _applicantType == 'COMPANY'
                              ? '🏢  Company'
                              : '👤  Individual',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildProfileFields(),
                  const SizedBox(height: 10),

                  // Location (ward + village) selector
                  LocationSelector(
                    selectedWardId: _wardId,
                    selectedVillageId: _villageId,
                    onWardChanged: (wardId, _) => setState(() {
                      _wardId = wardId;
                      _villageId = null; // reset village when ward changes
                    }),
                    onVillageChanged: (villageId, _) => setState(() {
                      _villageId = villageId;
                    }),
                    isRequired: true,
                  ),

                  const SizedBox(height: 28),

                  // ── Dynamic / service fields ────────────────────────────
                  if (dynamicFields.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const _SectionHeader(
                      icon: Icons.list_alt_outlined,
                      title: 'Additional Information',
                    ),
                    const SizedBox(height: 14),
                    ...dynamicFields
                        .map((f) => _buildDynamicFieldRow(f))
                        .where((w) => w != null)
                        .cast<Widget>(),
                  ],

                  // ── Documents section ────────────────────────────────────
                  if (requiredDocs.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const _SectionHeader(
                      icon: Icons.description_outlined,
                      title: 'Documents',
                    ),
                    const SizedBox(height: 14),
                    ...requiredDocs.map(
                      (reqDoc) => _buildDocumentRow(reqDoc, uploadedDocMap),
                    ),
                  ],

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Sub-builders
  // ---------------------------------------------------------------------------

  /// Shared Scaffold wrapper so all async states get the same AppBar.
  Widget _scaffold({required Widget child}) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundWhite,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Fix Grower Record',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
      body: SafeArea(child: child),
      bottomNavigationBar: _BottomSaveBar(
        isSaving: _isSaving,
        isDirty: _isDirty,
        onSave: _save,
      ),
    );
  }

  Widget _buildProfileFields() {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Color(0xFFE0E0E0)),
    );
    final inputDecoration = InputDecoration(
      filled: true,
      fillColor: const Color(0xFFF9F9F9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border,
      enabledBorder: border,
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: Colors.red, width: 1.5),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // First name + Last name side by side
        Row(
          children: [
            Expanded(
              child: _LabeledField(
                label: 'First Name *',
                child: TextFormField(
                  controller: _firstNameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: inputDecoration.copyWith(hintText: 'First name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _LabeledField(
                label: 'Last Name *',
                child: TextFormField(
                  controller: _lastNameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: inputDecoration.copyWith(hintText: 'Last name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        _LabeledField(
          label: 'Phone Number *',
          child: TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: inputDecoration.copyWith(hintText: '07XXXXXXXX'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
        ),
        const SizedBox(height: 12),

        _LabeledField(
          label: 'National ID',
          child: TextFormField(
            controller: _idNumberCtrl,
            decoration: inputDecoration.copyWith(
              hintText: 'ID number (optional)',
            ),
          ),
        ),
        const SizedBox(height: 12),

        _LabeledField(
          label: 'Email',
          child: TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: inputDecoration.copyWith(hintText: 'Email (optional)'),
          ),
        ),
        const SizedBox(height: 12),

        _LabeledField(
          label: 'Address',
          child: TextFormField(
            controller: _addressCtrl,
            decoration: inputDecoration.copyWith(
              hintText: 'Address (optional)',
            ),
          ),
        ),
        const SizedBox(height: 12),

        _LabeledField(
          label: 'Business Name',
          child: TextFormField(
            controller: _businessNameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: inputDecoration.copyWith(
              hintText: 'Business / company name ',
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget? _buildDynamicFieldRow(Map<String, dynamic> field) {
    final fieldId = field['field_id'] as String? ?? '';

    // Use human-readable field name from required_fields join; fall back to ID
    final label = (field['field_name'] as String?)?.isNotEmpty == true
        ? field['field_name'] as String
        : fieldId;
    final fieldType = (field['field_type'] as String? ?? 'TEXT').toUpperCase();

    // Skip file/document/camera/photo fields — not editable in fix form
    if (fieldType == 'FILE' ||
        fieldType == 'DOCUMENT' ||
        fieldType == 'CAMERA' ||
        fieldType == 'PHOTO' ||
        FarmerPhotoCaptureField.isCameraField(label, null)) {
      return null;
    }

    final rawOptions = field['field_options'] as String?;

    final ctrl = _dynamicCtrlMap[fieldId];
    if (ctrl == null) return null;

    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Color(0xFFE0E0E0)),
    );
    final inputDecoration = InputDecoration(
      filled: true,
      fillColor: const Color(0xFFF9F9F9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border,
      enabledBorder: border,
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
      ),
    );

    Widget formField;
    if ((fieldType == 'SELECT' || fieldType == 'DROPDOWN') &&
        rawOptions != null &&
        rawOptions.isNotEmpty) {
      // Parse options — stored as JSON array of strings or {value, label} objects
      List<String> options = [];
      try {
        final decoded = jsonDecode(rawOptions) as List<dynamic>;
        options = decoded.map((o) {
          if (o is Map) {
            return (o['value'] ?? o['label'] ?? o.toString()).toString();
          }
          return o.toString();
        }).toList();
      } catch (_) {
        options = [];
      }
      if (options.isNotEmpty) {
        final currentValue = options.contains(ctrl.text) ? ctrl.text : null;
        formField = DropdownButtonFormField<String>(
          initialValue: currentValue,
          decoration: inputDecoration,
          isExpanded: true,
          hint: Text(
            'Select $label',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          ),
          items: options
              .map(
                (opt) => DropdownMenuItem(
                  value: opt,
                  child: Text(opt, style: const TextStyle(fontSize: 14)),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val != null) setState(() => ctrl.text = val);
          },
        );
      } else {
        // Options couldn't be parsed — fall back to plain text
        formField = TextFormField(
          controller: ctrl,
          decoration: inputDecoration.copyWith(hintText: label),
        );
      }
    } else {
      formField = TextFormField(
        controller: ctrl,
        decoration: inputDecoration.copyWith(hintText: label),
        keyboardType: fieldType == 'NUMBER'
            ? TextInputType.number
            : TextInputType.text,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _LabeledField(label: label, child: formField),
    );
  }

  Widget _buildDocumentRow(
    Map<String, dynamic> reqDoc,
    Map<String, Map<String, dynamic>> uploadedDocMap,
  ) {
    final docId = reqDoc['server_id'] as String? ?? '';
    final docName = reqDoc['name'] as String? ?? 'Document';
    final isRequired = (reqDoc['required'] as int? ?? 0) == 1;
    final existingDoc = uploadedDocMap[docId];
    final isReplacing = _replacingDocIds.contains(docId);
    final newUpload = _newDocUploads[docId];
    final showPicker =
        (existingDoc == null || isReplacing) && newUpload == null;
    final labelText = isRequired ? '$docName *' : docName;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Already-uploaded doc chip (from DB) ──────────────────────────
          if (existingDoc != null && !isReplacing && newUpload == null) ...[
            Text(
              labelText,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: AppColors.success, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      existingDoc['file_name'] as String? ?? 'Uploaded',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.success,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () =>
                        setState(() => _replacingDocIds.add(docId)),
                    child: Text(
                      'Replace',
                      style: TextStyle(fontSize: 12, color: AppTheme.primary),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ── Newly picked file chip (from this session) ─────────────────
          if (newUpload != null) ...[
            Text(
              labelText,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.attach_file,
                    color: AppTheme.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      newUpload.fileName,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.primary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => setState(() {
                      _newDocUploads.remove(docId);
                      _replacingDocIds.remove(docId);
                    }),
                    child: Text(
                      'Remove',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.destructive,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ── File picker ──────────────────────────────────────────────────
          if (showPicker)
            DocumentUploadField(
              labelText: isReplacing ? 'Replace: $docName' : labelText,
              required: isRequired && existingDoc == null,
              onFileChanged: (result) {
                if (result != null) {
                  setState(() {
                    _newDocUploads[docId] = result;
                    _replacingDocIds.remove(docId);
                  });
                }
              },
            ),

          // ── Cancel replace link ──────────────────────────────────────────
          if (isReplacing && newUpload == null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => setState(() => _replacingDocIds.remove(docId)),
                child: Text(
                  'Cancel',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private widgets
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.destructive.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.destructive.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: AppColors.destructive, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Server Rejection Reason',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.destructive,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.destructive.withValues(alpha: 0.85),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _BottomSaveBar extends StatelessWidget {
  final bool isSaving;
  final bool isDirty;
  final VoidCallback onSave;
  const _BottomSaveBar({
    required this.isSaving,
    required this.isDirty,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: (isSaving || !isDirty) ? null : onSave,
          icon: isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_outlined, size: 18),
          label: Text(isSaving ? 'Saving…' : 'Save Changes'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.grey.shade300,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

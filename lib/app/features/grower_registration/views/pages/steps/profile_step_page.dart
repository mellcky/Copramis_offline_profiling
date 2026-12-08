import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:copramis_tool/app/shared/widgets/forms/document_upload_field.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/features/grower_registration/providers/grower_registration_provider.dart';
import 'package:copramis_tool/app/features/grower_registration/providers/registration_data_providers.dart';
import 'package:copramis_tool/app/core/utils/validators/location_validator.dart';
import '../../widgets/profile_form_fields.dart';
import '../../widgets/location_selector_widget.dart';

/// Profile step
class ProfileStepPage extends ConsumerStatefulWidget {
  final VoidCallback onContinue;
  const ProfileStepPage({super.key, required this.onContinue});
  @override
  ConsumerState<ProfileStepPage> createState() => _ProfileStepPageState();
}

class _ProfileStepPageState extends ConsumerState<ProfileStepPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _businessNameCtrl = TextEditingController();
  final _tinNumberCtrl = TextEditingController();
  String? _selectedApplicantType;
  final _applicantTypes = ['INDIVIDUAL', 'COMPANY'];

  // Location state
  String? _growerWardId;
  String? _growerVillageId;

  // Dropdown / location error state
  String? _applicantTypeError;
  String? _wardError;
  String? _villageError;

  // Document uploads state - Map of document ID to FileUploadResult
  final Map<String, FileUploadResult?> _uploadedDocuments = {};

  @override
  void initState() {
    super.initState();
    // Restore all data synchronously — no postFrameCallback = no flicker
    final data = ref.read(profileDataProvider);
    _firstNameCtrl.text = data.firstName;
    _lastNameCtrl.text = data.lastName;
    _emailCtrl.text = data.email;
    _phoneCtrl.text = data.phoneNumber;
    _addressCtrl.text = data.address;
    _businessNameCtrl.text = data.businessName;
    _tinNumberCtrl.text = data.tinNumber;
    _selectedApplicantType = data.applicantType;
    _growerWardId = data.wardId;
    _growerVillageId = data.villageId;

    // Restore documents uploaded before navigating away
    final persistedDocs = ref.read(uploadedDocumentsProvider);
    for (final entry in persistedDocs.entries) {
      final result = FileUploadResult.fromJson(entry.value);
      if (result != null) {
        _uploadedDocuments[entry.key] = result;
      }
    }
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _businessNameCtrl.dispose();
    _tinNumberCtrl.dispose();
    super.dispose();
  }

  void _handleContinue() {
    // Validate all text FormFields (shakes + shows inline errors).
    final fieldsValid = _formKey.currentState?.validate() ?? true;

    // Validate DropdownMenu fields that are outside the Form.
    final applicantTypeErr = _selectedApplicantType == null
        ? 'Please select an applicant type'
        : null;
    final wardErr = validateWard(_growerWardId);
    final villageErr = validateVillage(_growerVillageId);

    setState(() {
      _applicantTypeError = applicantTypeErr;
      _wardError = wardErr;
      _villageError = villageErr;
    });

    if (!fieldsValid ||
        applicantTypeErr != null ||
        wardErr != null ||
        villageErr != null) {
      return;
    }

    final firstName = _firstNameCtrl.text.trim();
    final lastName = _lastNameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final address = _addressCtrl.text.trim();
    final businessName = _businessNameCtrl.text.trim();
    final tinNumber = _tinNumberCtrl.text.trim();
    final villageId = _growerVillageId;

    // DEBUG: Log what is being saved to profileDataProvider
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('[Profile] 💾 Saving profile data:');
    debugPrint(
      '[Profile]   firstName    = "$firstName" (empty: ${firstName.isEmpty})',
    );
    debugPrint(
      '[Profile]   lastName     = "$lastName" (empty: ${lastName.isEmpty})',
    );
    debugPrint('[Profile]   email        = "$email"');
    debugPrint('[Profile]   phone        = "$phone" (empty: ${phone.isEmpty})');
    debugPrint('[Profile]   address      = "$address"');
    debugPrint('[Profile]   businessName = "$businessName"');
    debugPrint('[Profile]   tinNumber    = "$tinNumber"');
    debugPrint(
      '[Profile]   villageId    = "$villageId" (null: ${villageId == null})',
    );
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

    ref.read(profileDataProvider.notifier)
      ..updateFirstName(firstName)
      ..updateLastName(lastName)
      ..updateEmail(email)
      ..updatePhoneNumber(phone)
      ..updateAddress(address)
      ..updateBusinessName(businessName)
      ..updateTinNumber(tinNumber)
      ..updateVillageId(villageId);

    // DEBUG: Verify saved data
    final saved = ref.read(profileDataProvider);
    debugPrint(
      '[Profile] ✅ Saved — isValid=${saved.isValid} '
      '(fn=${saved.firstName.isNotEmpty}, ln=${saved.lastName.isNotEmpty}, '
      'ph=${saved.phoneNumber.isNotEmpty}, village=${saved.villageId != null})',
    );

    // Persist uploaded documents to provider so the submission notifier can
    // access them in step 3 (after this widget is no longer in the tree).
    // Merge with any existing entries (preserves base64 loaded in edit mode).
    final existing = ref.read(uploadedDocumentsProvider);
    final docsToSave = Map<String, Map<String, dynamic>>.from(existing);
    _uploadedDocuments.forEach((docId, result) {
      if (result != null) {
        docsToSave[docId] = result.toJson();
      }
    });
    ref.read(uploadedDocumentsProvider.notifier).setDocuments(docsToSave);
    debugPrint(
      '[Profile] 📄 Persisted ${docsToSave.length} document(s) to provider',
    );

    widget.onContinue();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.backgroundWhite,
    resizeToAvoidBottomInset: true,
    body: SafeArea(
      child: Column(
        children: [
          Expanded(child: _buildForm()),
          _buildButton(),
        ],
      ),
    ),
  );

  Widget _buildForm() => CustomScrollView(
    physics: const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    ),
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Application Information Header
                  const Text(
                    'Application Information',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ProfileFormFields(
                    firstNameController: _firstNameCtrl,
                    lastNameController: _lastNameCtrl,
                    emailController: _emailCtrl,
                    phoneController: _phoneCtrl,
                    addressController: _addressCtrl,
                    businessNameController: _businessNameCtrl,
                    tinNumberController: _tinNumberCtrl,
                    selectedApplicantType: _selectedApplicantType,
                    applicantTypes: _applicantTypes,
                    applicantTypeError: _applicantTypeError,
                    onApplicantTypeChanged: (value) {
                      setState(() {
                        _selectedApplicantType = value;
                        _applicantTypeError = null; // clear on selection
                      });
                      // Persist immediately so it survives navigation
                      ref
                          .read(profileDataProvider.notifier)
                          .updateApplicantType(value);
                    },
                  ),
                  const SizedBox(height: 32),
                  // Location Section
                  const Text(
                    'Location',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LocationSelector(
                    selectedWardId: _growerWardId,
                    selectedVillageId: _growerVillageId,
                    wardError: _wardError,
                    villageError: _villageError,
                    onWardChanged: (wardId, wardName) {
                      setState(() {
                        _growerWardId = wardId;
                        _growerVillageId = null;
                        _wardError = null; // clear on selection
                        _villageError = null;
                      });
                      // Persist immediately so it survives navigation
                      ref
                          .read(profileDataProvider.notifier)
                          .updateWardId(wardId);
                    },
                    onVillageChanged: (villageId, villageName) {
                      setState(() {
                        _growerVillageId = villageId;
                        _villageError = null; // clear on selection
                      });
                      // Persist immediately
                      ref
                          .read(profileDataProvider.notifier)
                          .updateVillageId(villageId);
                    },
                    isRequired: true,
                    wardLabel: 'Grower Ward',
                    villageLabel: 'Grower Village',
                  ),
                  const SizedBox(height: 32),

                  // Documents Section
                  if (_selectedApplicantType != null) ...[
                    const Text(
                      'Required Documents',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDocumentsList(),
                    const SizedBox(height: 32),
                  ],
                ],
              ),
            ),
          ]),
        ),
      ),
    ],
  );

  Widget _buildDocumentsList() {
    final documentType = _selectedApplicantType ?? 'Individual';
    final documentsAsync = ref.watch(requiredDocumentsProvider(documentType));

    return documentsAsync.when(
      data: (documents) {
        if (documents.isEmpty) {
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
                    'No documents required for this applicant type.',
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
          children: documents.map((doc) {
            return Container(
              margin: const EdgeInsets.only(bottom: 20),
              child: DocumentUploadField(
                labelText: doc.name,
                helpText: doc.description,
                allowedExtensions: doc.formatsList.isNotEmpty
                    ? doc.formatsList
                    : null,
                maxFileSizeBytes: doc.maxFileSizeBytes,
                initialFile: _uploadedDocuments[doc.serverId],
                required: doc.required,
                onFileChanged: (result) {
                  setState(() {
                    _uploadedDocuments[doc.serverId] = result;
                  });
                  // Immediately persist so documents survive navigation.
                  // Merge with existing entries to preserve base64 from edit-load.
                  final existingDocs = ref.read(uploadedDocumentsProvider);
                  final docsToSave = Map<String, Map<String, dynamic>>.from(
                    existingDocs,
                  );
                  _uploadedDocuments.forEach((docId, r) {
                    if (r != null) docsToSave[docId] = r.toJson();
                  });
                  ref
                      .read(uploadedDocumentsProvider.notifier)
                      .setDocuments(docsToSave);
                  debugPrint(
                    '[Profile] Document uploaded: ${doc.name} - '
                    '${result?.fileName ?? "removed"}',
                  );
                },
              ),
            );
          }).toList(),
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
            Text('Loading required documents...'),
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
                'Error loading documents: $error',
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

  Widget _buildButton() => Container(
    padding: const EdgeInsets.all(20),
    child: SharedButton(
      onPressed: _handleContinue,
      label: const Text(
        'Continue',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      trailingIcon: const Icon(
        Icons.arrow_forward,
        color: Colors.white,
        size: 20,
      ),
    ),
  );
}

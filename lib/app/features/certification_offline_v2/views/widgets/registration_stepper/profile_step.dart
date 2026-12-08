import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/core/utils/validators/certification_v2_phone.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/offline_operation.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/party_document_requirement.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/party_documents_section.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/reference_option.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/step_layout.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/standard_dropdown_menu.dart';
import 'package:material_ui/material_ui.dart';

class RegistrationProfileStep extends StatelessWidget {
  const RegistrationProfileStep({
    super.key,
    required this.subject,
    required this.operation,
    required this.hasProfile,
    required this.hasProfileIdentifier,
    required this.identityType,
    required this.identityNumber,
    required this.partyType,
    required this.firstName,
    required this.lastName,
    required this.businessName,
    required this.tradingName,
    required this.tinNumber,
    required this.ninNumber,
    required this.brelaNumber,
    required this.email,
    required this.phone,
    required this.alternatePhone,
    required this.address,
    required this.wardId,
    required this.villageId,
    required this.villages,
    required this.wards,
    required this.documents,
    required this.documentFiles,
    required this.onChoiceChanged,
    required this.onProfileIdentifierChanged,
    required this.onIdentityTypeChanged,
    required this.onPartyTypeChanged,
    required this.onWardChanged,
    required this.onVillageChanged,
    required this.onDocumentsChanged,
    required this.showErrors,
    required this.validationTrigger,
    this.requireTin = false,
  });

  final String subject;
  final OfflineOperation operation;
  final bool hasProfile;
  final bool hasProfileIdentifier;
  final String identityType;
  final TextEditingController identityNumber;
  final String partyType;
  final TextEditingController firstName;
  final TextEditingController lastName;
  final TextEditingController businessName;
  final TextEditingController tradingName;
  final TextEditingController tinNumber;
  final TextEditingController ninNumber;
  final TextEditingController brelaNumber;
  final TextEditingController email;
  final TextEditingController phone;
  final TextEditingController alternatePhone;
  final TextEditingController address;
  final String? wardId;
  final String? villageId;
  final List<RegistrationReferenceOption> villages;
  final List<RegistrationReferenceOption> wards;
  final List<PartyDocumentRequirement> documents;
  final Map<String, FileUploadResult?> documentFiles;
  final ValueChanged<bool> onChoiceChanged;
  final ValueChanged<bool> onProfileIdentifierChanged;
  final ValueChanged<String> onIdentityTypeChanged;
  final ValueChanged<String> onPartyTypeChanged;
  final ValueChanged<String?> onWardChanged;
  final ValueChanged<String?> onVillageChanged;
  final ValueChanged<Map<String, FileUploadResult?>> onDocumentsChanged;
  final bool showErrors;
  final int validationTrigger;
  final bool requireTin;

  List<RegistrationReferenceOption> get _villages => villages
      .where((village) => village.wardId == null || village.wardId == wardId)
      .toList();

  @override
  Widget build(BuildContext context) => RegistrationStepBody(
    title: 'Business profile',
    subtitle: 'Does this $subject already have a COPRA business profile?',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BinaryRegistrationChoice(
          value: hasProfile,
          yes: 'Yes, find existing profile',
          no: 'Leave unchecked to capture a new business profile for this registration.',
          onChanged: onChoiceChanged,
        ),
        const SizedBox(height: 20),
        if (hasProfile) ...[
          BinaryRegistrationChoice(
            value: hasProfileIdentifier,
            yes: requireTin
                ? 'I have the warehouse owner\'s TIN number'
                : 'I have a NIDA, TIN, or BRELA number',
            no: 'Leave unchecked to capture the business profile details for review.',
            onChanged: onProfileIdentifierChanged,
          ),
          const SizedBox(height: 20),
          if (hasProfileIdentifier) _existingProfile() else _newProfile(),
        ] else
          _newProfile(),
      ],
    ),
  );

  Widget _existingProfile() => Column(
    children: [
      StandardDropdownMenu(
        label: 'Identity type',
        hintText: 'Select identity type',
        initialSelection: identityType,
        options: requireTin
            ? const [DropdownOption(value: 'TIN', label: 'TIN number')]
            : const [
                DropdownOption(value: 'NIDA', label: 'NIDA number'),
                DropdownOption(value: 'TIN', label: 'TIN number'),
                DropdownOption(value: 'BRELA', label: 'BRELA number'),
              ],
        onSelected: (value) =>
            onIdentityTypeChanged(value ?? (requireTin ? 'TIN' : 'NIDA')),
      ),
      const SizedBox(height: 14),
      CustomTextField(
        controller: identityNumber,
        labelText: '$identityType number',
        validator: _required('Identity number'),
        validationTrigger: validationTrigger,
      ),
      const RegistrationHelperText(
        'The profile is verified and linked when this registration syncs.',
      ),
    ],
  );

  Widget _newProfile() {
    final isCompany = partyType == 'COMPANY';
    final requirements = documents
        .where((document) => document.partyType == partyType)
        .toList();
    return Column(
      children: [
        StandardDropdownMenu(
          label: 'Business profile type',
          hintText: 'Select business profile type',
          initialSelection: partyType,
          options: const [
            DropdownOption(value: 'INDIVIDUAL', label: 'Individual'),
            DropdownOption(value: 'COMPANY', label: 'Company'),
          ],
          onSelected: (value) => onPartyTypeChanged(value ?? 'INDIVIDUAL'),
        ),
        const SizedBox(height: 14),
        if (isCompany) ...[
          CustomTextField(
            controller: businessName,
            labelText: 'Legal business name',
            validator: _required('Legal business name'),
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: tradingName,
            labelText: 'Trading name',
            validator: _required('Trading name'),
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: tinNumber,
            labelText: 'TIN number',
            validator: _required('TIN number'),
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: brelaNumber,
            labelText: 'BRELA number',
            validator: _required('BRELA number'),
            validationTrigger: validationTrigger,
          ),
        ] else ...[
          CustomTextField(
            controller: firstName,
            labelText: 'Full name',
            validator: _required('Full name'),
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: lastName,
            labelText: 'Business name',
            validator: _required('Business name'),
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: ninNumber,
            labelText: 'NIDA number (optional)',
            validationTrigger: validationTrigger,
          ),
          if (requireTin) ...[
            const SizedBox(height: 14),
            CustomTextField(
              controller: tinNumber,
              labelText: 'TIN number',
              validator: _required('TIN number'),
              validationTrigger: validationTrigger,
            ),
          ],
        ],
        const SizedBox(height: 14),
        CustomTextField(
          controller: phone,
          labelText: 'Phone number',
          hintText: '0712 345 678',
          keyboardType: TextInputType.phone,
          inputFormatters: CertificationV2Phone.inputFormatters,
          validator: CertificationV2Phone.validate,
          validationTrigger: validationTrigger,
        ),
        const SizedBox(height: 14),
        CustomTextField(
          controller: alternatePhone,
          labelText: 'Alternate phone (optional)',
          hintText: '0712 345 678',
          keyboardType: TextInputType.phone,
          inputFormatters: CertificationV2Phone.inputFormatters,
          validator: (value) =>
              CertificationV2Phone.validate(value, required: false),
          validationTrigger: validationTrigger,
        ),
        const SizedBox(height: 14),
        CustomTextField(
          controller: email,
          labelText: 'Email (optional)',
          keyboardType: TextInputType.emailAddress,
          validationTrigger: validationTrigger,
        ),
        const SizedBox(height: 14),
        CustomTextField(
          controller: address,
          labelText: 'Physical address',
          maxLines: 2,
          validator: _required('Physical address'),
          validationTrigger: validationTrigger,
        ),
        const SizedBox(height: 14),
        StandardDropdownMenu(
          key: ValueKey(wardId),
          label: 'Profile ward',
          hintText: 'Select ward',
          initialSelection: wardId,
          errorText: showErrors && wardId == null ? 'Select a ward.' : null,
          options: wards
              .map((ward) => DropdownOption(value: ward.id, label: ward.label))
              .toList(),
          onSelected: onWardChanged,
        ),
        const SizedBox(height: 14),
        StandardDropdownMenu(
          key: ValueKey('${wardId}_$villageId'),
          label: 'Profile village',
          hintText: 'Select village',
          initialSelection: villageId,
          enabled: wardId != null,
          errorText: showErrors && villageId == null
              ? 'Select a village.'
              : null,
          options: _villages
              .map(
                (village) =>
                    DropdownOption(value: village.id, label: village.label),
              )
              .toList(),
          onSelected: onVillageChanged,
        ),
        if (isCompany && requirements.isNotEmpty) ...[
          const SizedBox(height: 24),
          PartyDocumentsSection(
            requirements: requirements,
            files: documentFiles,
            onChanged: onDocumentsChanged,
            showErrors: showErrors,
          ),
        ],
      ],
    );
  }

  String? Function(String?) _required(String label) =>
      (value) =>
          value == null || value.trim().isEmpty ? '$label is required.' : null;
}

import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/utils/validators/certification_v2_phone.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/step_layout.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/shake_widget.dart';
import 'package:copramis_tool/app/shared/widgets/forms/standard_dropdown_menu.dart';
import 'package:material_ui/material_ui.dart';

class RegistrationAccountStep extends StatelessWidget {
  const RegistrationAccountStep({
    super.key,
    required this.subject,
    required this.hasAccount,
    required this.username,
    required this.email,
    required this.phone,
    required this.identityType,
    required this.identityValue,
    required this.firstName,
    required this.middleName,
    required this.lastName,
    required this.sex,
    required this.ageGroup,
    required this.onChoiceChanged,
    required this.onIdentityTypeChanged,
    required this.onSexChanged,
    required this.onAgeGroupChanged,
    required this.showErrors,
    required this.validationTrigger,
  });
  final String subject;
  final bool hasAccount;
  final TextEditingController username;
  final TextEditingController email;
  final TextEditingController phone;
  final String? identityType;
  final TextEditingController identityValue;
  final TextEditingController firstName;
  final TextEditingController middleName;
  final TextEditingController lastName;
  final String? sex;
  final String? ageGroup;
  final ValueChanged<bool> onChoiceChanged;
  final ValueChanged<String?> onIdentityTypeChanged;
  final ValueChanged<String?> onSexChanged;
  final ValueChanged<String?> onAgeGroupChanged;
  final bool showErrors;
  final int validationTrigger;

  @override
  Widget build(BuildContext context) => RegistrationStepBody(
    title: 'Account details',
    subtitle: 'Does this $subject already have a COPRA Portal account?',
    titleAlignment: TextAlign.center,
    titleFontSize: 20,
    child: Column(
      children: [
        BinaryRegistrationChoice(
          value: hasAccount,
          yes: 'I already have a COPRA Portal account',
          no: 'Leave unchecked to create an account when this registration syncs.',
          onChanged: onChoiceChanged,
        ),
        const SizedBox(height: 20),
        if (hasAccount) ...[
          CustomTextField(
            controller: username,
            labelText: 'phone number or email',
            prefixIcon: const Icon(Icons.person_outline),
            validator: _required('Phone number or email'),
            validationTrigger: validationTrigger,
          ),
          const RegistrationHelperText(
            'The phone number or email will be verified when this registration syncs.',
          ),
        ] else ...[
          CustomTextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            labelText: 'Phone number',
            prefixIcon: const Icon(Icons.phone_outlined),
            inputFormatters: CertificationV2Phone.inputFormatters,
            validator: CertificationV2Phone.validate,
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: firstName,
            labelText: 'First name',
            hintText: 'Enter first name',
            prefixIcon: const Icon(Icons.person_outline),
            keyboardType: TextInputType.name,
            validator: _required('First name'),
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: middleName,
            labelText: 'Middle name (optional)',
            hintText: 'Enter middle name',
            prefixIcon: const Icon(Icons.person_outline),
            keyboardType: TextInputType.name,
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: lastName,
            labelText: 'Last name',
            hintText: 'Enter last name',
            prefixIcon: const Icon(Icons.person_outline),
            keyboardType: TextInputType.name,
            validator: _required('Last name'),
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            labelText: 'Email address (optional)',
            hintText: 'Enter email address',
            prefixIcon: const Icon(Icons.email_outlined),
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          _SexRadioField(
            value: sex,
            onChanged: onSexChanged,
            errorText: showErrors && sex == null ? 'Select gender.' : null,
            validationTrigger: validationTrigger,
          ),
          const SizedBox(height: 14),
          StandardDropdownMenu(
            label: 'Age group',
            hintText: 'Select age group',
            initialSelection: ageGroup,
            leadingIcon: const Icon(Icons.calendar_today_outlined),
            errorText: showErrors && ageGroup == null
                ? 'Select an age group.'
                : null,
            options: const [
              DropdownOption(value: 'YOUNG_ADULTHOOD', label: '18–33 years'),
              DropdownOption(
                value: 'EARLY_MIDDLE_ADULTHOOD',
                label: '34–49 years',
              ),
              DropdownOption(
                value: 'LATE_MIDDLE_ADULTHOOD',
                label: '50–65 years',
              ),
              DropdownOption(value: 'OLD', label: '66–81 years'),
              DropdownOption(value: 'ELDERLY', label: '82–120 years'),
            ],
            onSelected: onAgeGroupChanged,
          ),
          const SizedBox(height: 14),
          StandardDropdownMenu(
            label: 'Identity type (optional)',
            hintText: 'Select identity type',
            initialSelection: identityType,
            errorText: showErrors && identityValue.text.trim().isNotEmpty && identityType == null
                ? 'Select an identity type.' : null,
            options: const [
              DropdownOption(value: 'NIN', label: 'NIDA number'),
              DropdownOption(value: 'TIN', label: 'TIN number'),
            ],
            onSelected: onIdentityTypeChanged,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: identityValue,
            labelText: identityType == null ? 'Identity number (optional)' : '$identityType number (optional)',
            hintText: identityType == null ? 'Enter identity number' : 'Enter $identityType number',
            prefixIcon: const Icon(Icons.badge_outlined),
            validationTrigger: validationTrigger,
          ),
          const RegistrationHelperText(
            'The account is provisioned securely when this registration syncs.',
          ),
        ],
      ],
    ),
  );

  String? Function(String?) _required(String label) =>
      (value) =>
          value == null || value.trim().isEmpty ? '$label is required.' : null;
}

class _SexRadioField extends StatelessWidget {
  const _SexRadioField({
    required this.value,
    required this.onChanged,
    required this.errorText,
    required this.validationTrigger,
  });

  final String? value;
  final ValueChanged<String?> onChanged;
  final String? errorText;
  final int validationTrigger;

  @override
  Widget build(BuildContext context) => ShakeWidget(
    errorText: errorText,
    shakeTrigger: validationTrigger,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: errorText == null ? Colors.grey.shade300 : Colors.red,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.wc, size: 20, color: Colors.black45),
              const SizedBox(width: 8),
              Text(
                'Gender',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          RadioGroup<String>(
            groupValue: value,
            onChanged: onChanged,
            child: Row(
              children: [_option('MALE', 'Male'), _option('FEMALE', 'Female')],
            ),
          ),
          if (errorText != null) ...[
            const SizedBox(height: 2),
            Text(
              errorText!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _option(String optionValue, String label) => Expanded(
    child: InkWell(
      onTap: () => onChanged(optionValue),
      borderRadius: BorderRadius.circular(8),
      child: Row(
        children: [
          Radio<String>(
            value: optionValue,
            activeColor: AppTheme.primary,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
          Text(label),
        ],
      ),
    ),
  );
}

import 'package:copramis_tool/app/core/utils/validators/business_name_validator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/shake_widget.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:copramis_tool/app/core/utils/validators/name_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/email_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/phone_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/address_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/tin_validator.dart';

/// Profile form fields widget
class ProfileFormFields extends StatelessWidget {
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final TextEditingController businessNameController;
  final TextEditingController tinNumberController;
  final String? selectedApplicantType;
  final List<String> applicantTypes;
  final Function(String?) onApplicantTypeChanged;

  /// When non-null, shows a red error below the Applicant Type dropdown.
  final String? applicantTypeError;

  const ProfileFormFields({
    super.key,
    required this.firstNameController,
    required this.lastNameController,
    required this.emailController,
    required this.phoneController,
    required this.addressController,
    required this.businessNameController,
    required this.tinNumberController,
    required this.selectedApplicantType,
    required this.applicantTypes,
    required this.onApplicantTypeChanged,
    this.applicantTypeError,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Applicant Type Dropdown - Matching copramis mobile style
        ShakeWidget(
          errorText: applicantTypeError,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownMenu<String>(
                initialSelection: selectedApplicantType,
                expandedInsets: EdgeInsets.zero,
                label: const Text('Applicant Type *'),
                hintText: 'Select applicant type',
                leadingIcon: const Icon(Icons.category_outlined, size: 20),
                textStyle: const TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                  fontWeight: FontWeight.w400,
                ),
                inputDecorationTheme: InputDecorationTheme(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: applicantTypeError != null
                          ? Colors.red
                          : Colors.grey.shade300,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: applicantTypeError != null
                          ? Colors.red
                          : Colors.grey.shade300,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppTheme.primary,
                      width: 2,
                    ),
                  ),
                ),
                menuStyle: MenuStyle(
                  backgroundColor: WidgetStateProperty.all(Colors.white),
                  shape: WidgetStateProperty.all(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  elevation: WidgetStateProperty.all(4),
                  padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
                menuHeight: 300,
                dropdownMenuEntries: applicantTypes.map((type) {
                  return DropdownMenuEntry<String>(value: type, label: type);
                }).toList(),
                onSelected: onApplicantTypeChanged,
              ),
              if (applicantTypeError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 16),
                  child: Text(
                    applicantTypeError!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // First Name
        CustomTextField(
          controller: firstNameController,
          labelText: 'First Name',
          hintText: 'Enter first name',
          prefixIcon: const Icon(Icons.person, size: 20),
          keyboardType: TextInputType.name,
          validator: (v) => validateName(v, label: 'First Name'),
        ),
        const SizedBox(height: 16),
        // Last Name
        CustomTextField(
          controller: lastNameController,
          labelText: 'Last Name',
          hintText: 'Enter last name',
          prefixIcon: const Icon(Icons.person_outline, size: 20),
          keyboardType: TextInputType.name,
          validator: (v) => validateName(v, label: 'Last Name'),
        ),
        const SizedBox(height: 16),
        // Business Name
        CustomTextField(
          controller: businessNameController,
          labelText: 'Business Name',
          hintText: 'Enter business name',
          prefixIcon: const Icon(Icons.business, size: 20),
          keyboardType: TextInputType.text,
          validator: (v) => validateBusinessName(v, label: 'Business Name'),
        ),
        const SizedBox(height: 16),
        // Email
        CustomTextField(
          controller: emailController,
          labelText: selectedApplicantType == 'COMPANY'
              ? 'Business Email (optional)'
              : 'Email (optional)',
          hintText: 'Enter email address',
          prefixIcon: const Icon(Icons.email, size: 20),
          keyboardType: TextInputType.emailAddress,
          validator: (v) => validateEmail(v, required: false),
        ),
        const SizedBox(height: 16),
        // TIN Number — shown only for COMPANY applicants
        if (selectedApplicantType == 'COMPANY') ...[
          CustomTextField(
            controller: tinNumberController,
            labelText: 'TIN Number',
            hintText: 'Enter TIN number',
            prefixIcon: const Icon(Icons.badge_outlined, size: 20),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            validator: validateTin,
          ),
          const SizedBox(height: 16),
        ],
        // Phone Number
        CustomTextField(
          controller: phoneController,
          labelText: 'Phone Number',
          hintText: 'Enter phone number',
          prefixIcon: const Icon(Icons.phone, size: 20),
          keyboardType: TextInputType.phone,
          inputFormatters: [LengthLimitingTextInputFormatter(10)],
          validator: validatePhone,
        ),
        const SizedBox(height: 16),
        // Physical Address
        CustomTextField(
          controller: addressController,
          labelText: 'Physical Address',
          hintText: 'Enter physical address',
          prefixIcon: const Icon(Icons.location_on, size: 20),
          maxLines: 2,
          validator: validateAddress,
        ),
      ],
    );
  }
}

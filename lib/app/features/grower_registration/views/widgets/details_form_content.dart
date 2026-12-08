import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'terms_checkbox.dart';
import 'dynamic_service_fields_widget.dart';

/// Form content for details step
class DetailsFormContent extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final bool agreedToTerms;
  final ValueChanged<bool> onTermsChanged;
  final Map<String, dynamic> dynamicFieldValues;
  final Function(String fieldId, dynamic value) onDynamicFieldChanged;

  /// Error text shown below the terms checkbox; null = no error.
  final String? termsError;

  const DetailsFormContent({
    super.key,
    required this.formKey,
    required this.agreedToTerms,
    required this.onTermsChanged,
    required this.dynamicFieldValues,
    required this.onDynamicFieldChanged,
    this.termsError,
  });

  @override
  Widget build(BuildContext context) => CustomScrollView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    physics: const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    ),
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Service Fields Section
                  const Text(
                    'Additional Service Fields',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DynamicServiceFields(
                    fieldValues: dynamicFieldValues,
                    onFieldChanged: onDynamicFieldChanged,
                  ),
                  const SizedBox(height: 32),
                  // Terms and Conditions
                  TermsCheckbox(
                    agreedToTerms: agreedToTerms,
                    onChanged: onTermsChanged,
                    errorText: termsError,
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ]),
        ),
      ),
    ],
  );
}

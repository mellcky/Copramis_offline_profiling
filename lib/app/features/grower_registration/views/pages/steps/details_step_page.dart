import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/features/grower_registration/providers/grower_registration_provider.dart';

import '../../widgets/submit_button_container.dart';
import '../../widgets/details_form_content.dart';

/// Details step - Additional information and confirmation
class DetailsStepPage extends ConsumerStatefulWidget {
  final Function(Map<String, dynamic> dynamicFields) onSubmit;
  final VoidCallback onBack;

  const DetailsStepPage({
    super.key,
    required this.onSubmit,
    required this.onBack,
  });

  @override
  ConsumerState<DetailsStepPage> createState() => _DetailsStepPageState();
}

class _DetailsStepPageState extends ConsumerState<DetailsStepPage> {
  final _formKey = GlobalKey<FormState>();
  bool _agreedToTerms = false;
  bool _isSubmitting = false;
  bool _termsError = false;
  final Map<String, dynamic> _dynamicFieldValues = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final detailsData = ref.read(detailsDataProvider);
      final savedFields = ref.read(savedDynamicFieldsProvider);
      setState(() {
        _agreedToTerms = detailsData.agreedToTerms;
        if (savedFields.isNotEmpty) {
          _dynamicFieldValues.addAll(savedFields);
        }
      });
    });
  }

  void _handleDynamicFieldChanged(String fieldName, dynamic value) {
    setState(() {
      _dynamicFieldValues[fieldName] = value;
    });
    debugPrint('[Registration] 📝 Dynamic field updated: $fieldName = $value');
  }

  Future<void> _handleSubmit() async {
    // Validate all dynamic text fields in the Form.
    final fieldsValid = _formKey.currentState!.validate();

    // Validate the terms checkbox independently (it is not a FormField).
    final bool termsValid = _agreedToTerms;
    setState(() => _termsError = !termsValid);

    if (!fieldsValid || !termsValid) {
      debugPrint('[Registration] ⚠️ Form validation failed');
      return;
    }

    setState(() => _isSubmitting = true);
    ref.read(detailsDataProvider.notifier).updateAgreedToTerms(_agreedToTerms);

    // Log dynamic field values for debugging
    debugPrint('[Registration] 📋 Dynamic field values: $_dynamicFieldValues');

    await Future.delayed(const Duration(milliseconds: 500));
    setState(() => _isSubmitting = false);
    widget.onSubmit(_dynamicFieldValues);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.backgroundWhite,
    body: GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: DetailsFormContent(
                formKey: _formKey,
                agreedToTerms: _agreedToTerms,
                onTermsChanged: (value) => setState(() {
                  _agreedToTerms = value;
                  if (value) _termsError = false; // clear error on tick
                }),
                dynamicFieldValues: _dynamicFieldValues,
                onDynamicFieldChanged: _handleDynamicFieldChanged,
                termsError: _termsError
                    ? 'You must agree to the terms and conditions'
                    : null,
              ),
            ),
            SubmitButtonContainer(
              onPressed: _isSubmitting ? null : _handleSubmit,
              isSubmitting: _isSubmitting,
              isEditMode:
                  ref.watch(registrationSubmissionNotifierProvider).editingId !=
                  null,
            ),
          ],
        ),
      ),
    ),
  );
}

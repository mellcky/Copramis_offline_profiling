import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';

/// Terms and conditions checkbox widget
class TermsCheckbox extends StatelessWidget {
  final bool agreedToTerms;
  final ValueChanged<bool> onChanged;

  /// When non-null, shows a red error message below the checkbox box.
  final String? errorText;

  const TermsCheckbox({
    super.key,
    required this.agreedToTerms,
    required this.onChanged,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasError ? Colors.red : Colors.grey.shade300,
              width: hasError ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Checkbox(
                value: agreedToTerms,
                onChanged: (value) => onChanged(value ?? false),
                activeColor: AppColors.primary,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'I confirm that all the information provided is accurate and I agree to the terms and conditions of the COPRAMIS Profiling Program.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(
              errorText!,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';

/// Submit button container for details step
class SubmitButtonContainer extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isSubmitting;
  final bool isEditMode;

  const SubmitButtonContainer({
    super.key,
    required this.onPressed,
    required this.isSubmitting,
    this.isEditMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = isSubmitting
        ? (isEditMode ? 'Updating...' : 'Submitting...')
        : (isEditMode ? 'Update Registration' : 'Submit Registration');
    return Container(
      padding: const EdgeInsets.all(20),
      child: SharedButton(
        onPressed: onPressed,
        isLoading: isSubmitting,
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        trailingIcon: isSubmitting
            ? null
            : const Icon(Icons.check_circle, color: Colors.white, size: 20),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../shared/widgets/buttons/shared_button.dart';

class StockSubmissionActions extends StatelessWidget {
  const StockSubmissionActions({
    super.key,
    required this.isSaving,
    required this.onSaveDraft,
    required this.onSave,
  });

  final bool isSaving;
  final VoidCallback onSaveDraft;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
    child: Row(
      children: [
        Expanded(
          child: SharedButton(
            onPressed: isSaving ? null : onSaveDraft,
            disabled: isSaving,
            type: ButtonType.outlined,
            color: AppColors.primary,
            label: const Text('Save Draft'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: SharedButton(
            onPressed: isSaving ? null : onSave,
            isLoading: isSaving,
            color: AppColors.primary,
            leadingIcon: const Icon(Icons.save_outlined),
            label: const Text('Save Offline Event'),
          ),
        ),
      ],
    ),
  );
}

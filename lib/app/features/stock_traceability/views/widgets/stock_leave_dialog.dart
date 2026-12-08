import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/modals/confirmation_choice_dialog.dart';

enum StockLeaveChoice { keepEditing, discard, saveDraft }

Future<StockLeaveChoice> showStockLeaveDialog(BuildContext context) async {
  return await showConfirmationChoiceDialog<StockLeaveChoice>(
        context: context,
        title: 'Leave this event?',
        message: 'Save your progress as a draft, or discard these changes.',
        icon: Icons.edit_note_rounded,
        choices: const [
          ConfirmationChoice(
            label: 'Save draft',
            value: StockLeaveChoice.saveDraft,
            style: ConfirmationChoiceStyle.primary,
          ),
          ConfirmationChoice(
            label: 'Keep editing',
            value: StockLeaveChoice.keepEditing,
          ),
          ConfirmationChoice(
            label: 'Discard changes',
            value: StockLeaveChoice.discard,
            style: ConfirmationChoiceStyle.destructive,
          ),
        ],
      ) ??
      StockLeaveChoice.keepEditing;
}

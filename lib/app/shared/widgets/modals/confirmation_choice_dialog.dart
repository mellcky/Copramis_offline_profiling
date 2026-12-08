import 'package:material_ui/material_ui.dart';

import '../../../core/themes/app_colors.dart';

enum ConfirmationChoiceStyle { primary, secondary, destructive }

class ConfirmationChoice<T> {
  const ConfirmationChoice({
    required this.label,
    required this.value,
    this.style = ConfirmationChoiceStyle.secondary,
  });

  final String label;
  final T value;
  final ConfirmationChoiceStyle style;
}

/// Shows the shared confirmation UI when a decision has more than two choices.
Future<T?> showConfirmationChoiceDialog<T>({
  required BuildContext context,
  required String title,
  required String message,
  required List<ConfirmationChoice<T>> choices,
  IconData icon = Icons.help_outline_rounded,
  Color accentColor = AppColors.primary,
}) => showDialog<T>(
  context: context,
  builder: (dialogContext) => Dialog(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: .1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: accentColor),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 24),
          for (var index = 0; index < choices.length; index++) ...[
            if (index > 0) const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: _ChoiceButton<T>(choice: choices[index]),
            ),
          ],
        ],
      ),
    ),
  ),
);

class _ChoiceButton<T> extends StatelessWidget {
  const _ChoiceButton({required this.choice});

  final ConfirmationChoice<T> choice;

  @override
  Widget build(BuildContext context) {
    void onPressed() => Navigator.pop(context, choice.value);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const padding = EdgeInsets.symmetric(vertical: 14);

    return switch (choice.style) {
      ConfirmationChoiceStyle.primary => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: padding,
          shape: shape,
        ),
        child: Text(choice.label),
      ),
      ConfirmationChoiceStyle.secondary => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          padding: padding,
          side: const BorderSide(color: AppColors.border),
          shape: shape,
        ),
        child: Text(choice.label),
      ),
      ConfirmationChoiceStyle.destructive => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.destructive,
          padding: padding,
          shape: shape,
        ),
        child: Text(choice.label),
      ),
    };
  }
}

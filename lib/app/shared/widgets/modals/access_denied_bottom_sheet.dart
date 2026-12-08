import 'package:material_ui/material_ui.dart';

import '../../../core/themes/app_theme.dart';
import '../buttons/shared_button.dart';
import 'modal_sheet.dart';

/// Standard eligibility-denied sheet for Grower / Premise actions.
Future<void> showAccessDeniedBottomSheet(
  BuildContext context, {
  required String message,
  VoidCallback? onAcknowledge,
}) {
  return showCustomBottomSheet<void>(
    context: context,
    isDismissible: false,
    showDragHandle: false,
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.block, size: 40, color: AppTheme.error),
          ),
          const SizedBox(height: 24),
          const Text(
            'Access Denied',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(
              fontSize: 15,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SharedButton(
            onPressed: () {
              Navigator.of(context).pop();
              onAcknowledge?.call();
            },
            color: AppTheme.error,
            label: const Text(
              'OK',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
}

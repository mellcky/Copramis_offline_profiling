import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'modal_sheet.dart';

/// Shows a success bottom sheet after push sync completes with no failures.
///
/// If [remainingErrorCount] > 0 the sheet also shows a warning that some
/// pre-existing growers still need attention and routes to fix them on dismiss.
Future<void> showSuccessSyncBottomSheet(
  BuildContext context, {
  required int successCount,
  String? serverMessage,
  int remainingErrorCount = 0,
  VoidCallback? onDone,
}) {
  final hasRemaining = remainingErrorCount > 0;
  return showCustomBottomSheet<void>(
    context: context,
    isDismissible: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Success icon
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_rounded,
              color: AppColors.success,
              size: 38,
            ),
          ),
          const SizedBox(height: 16),

          // Title
          const Text(
            'Sync Successful!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // Body — prefer server message, fall back to count summary
          Text(
            serverMessage ??
                '$successCount grower${successCount == 1 ? '' : 's'} '
                    'synced successfully to the server.',
            style: TextStyle(
              fontSize: 13.5,
              color: Colors.grey.shade600,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),

          // Remaining-errors note
          if (hasRemaining) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.warning,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$remainingErrorCount grower${remainingErrorCount == 1 ? '' : 's'} '
                      'still ${remainingErrorCount == 1 ? 'needs' : 'need'} attention. '
                      'Tap below to fix ${remainingErrorCount == 1 ? 'it' : 'them'}.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.warning,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Primary button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context, rootNavigator: true).pop();
                onDone?.call();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: hasRemaining
                    ? AppColors.warning
                    : AppColors.success,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(
                hasRemaining
                    ? 'Fix Remaining ($remainingErrorCount)'
                    : 'Great!',
              ),
            ),
          ),

          // "Done" secondary if there's a fix action
          if (hasRemaining) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).pop(),
                child: Text(
                  'Done',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
        ],
      ),
    ),
  );
}

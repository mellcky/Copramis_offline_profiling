import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'modal_sheet.dart';

/// Shows a bottom sheet for a failed or partially-failed push sync.
///
/// When [successCount] > 0 the sheet shows a "Partial Sync" heading with a
/// green/red summary row so the user knows some records went through.
Future<void> showFailedSyncBottomSheet(
  BuildContext context, {
  required int failedCount,
  required List<String> errorMessages,
  required VoidCallback onFixPressed,
  int successCount = 0,
}) {
  final isPartial = successCount > 0;

  return showCustomBottomSheet<void>(
    context: context,
    isDismissible: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon — warning for partial, lock for full failure
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: (isPartial ? AppColors.warning : AppColors.destructive)
                  .withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPartial
                  ? Icons.warning_amber_rounded
                  : Icons.lock_outline_rounded,
              color: isPartial ? AppColors.warning : AppColors.destructive,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),

          // Title
          Text(
            isPartial ? 'Partial Sync' : 'Registration Locked',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          // Summary row — only shown for partial success
          if (isPartial) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SummaryChip(
                  count: successCount,
                  label: 'Synced',
                  color: AppColors.success,
                  icon: Icons.check_circle_outline,
                ),
                const SizedBox(width: 10),
                _SummaryChip(
                  count: failedCount,
                  label: 'Failed',
                  color: AppColors.destructive,
                  icon: Icons.error_outline,
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Subtitle
          Text(
            isPartial
                ? '$failedCount record${failedCount == 1 ? '' : 's'} failed '
                      'and need${failedCount == 1 ? 's' : ''} correction before registering new growers.'
                : '$failedCount record${failedCount == 1 ? '' : 's'} '
                      'failed during the last sync. '
                      'Please fix the errors below before registering new growers.',
            style: TextStyle(
              fontSize: 13.5,
              color: Colors.grey.shade600,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),

          // Error messages from backend
          if (errorMessages.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 150),
              decoration: BoxDecoration(
                color: AppColors.destructive.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.destructive.withValues(alpha: 0.2),
                ),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(12),
                itemCount: errorMessages.length,
                separatorBuilder: (_, _) => Divider(
                  height: 12,
                  color: AppColors.destructive.withValues(alpha: 0.15),
                ),
                itemBuilder: (_, i) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 14,
                      color: AppColors.destructive,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        errorMessages[i],
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.destructive.withValues(alpha: 0.9),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Fix CTA
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context, rootNavigator: true).pop();
                onFixPressed();
              },
              icon: const Icon(Icons.build_outlined, size: 18),
              label: Text(
                'Fix ${failedCount == 1 ? 'Error' : 'Errors'} ($failedCount)',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.destructive,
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
            ),
          ),
          const SizedBox(height: 8),

          // Cancel
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    ),
  );
}

/// Small coloured chip used in the summary row.
class _SummaryChip extends StatelessWidget {
  final int count;
  final String label;
  final Color color;
  final IconData icon;

  const _SummaryChip({
    required this.count,
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            '$count $label',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Convenience wrapper — de-duplicates raw messages and forwards to [showFailedSyncBottomSheet].
Future<void> showFailedSyncBottomSheetFromMessages(
  BuildContext context, {
  required int failedCount,
  required List<String> rawMessages,
  required VoidCallback onFixPressed,
  int successCount = 0,
}) {
  final unique = rawMessages
      .map((m) => m.trim())
      .where((m) => m.isNotEmpty)
      .toSet()
      .toList();

  return showFailedSyncBottomSheet(
    context,
    failedCount: failedCount,
    errorMessages: unique,
    onFixPressed: onFixPressed,
    successCount: successCount,
  );
}

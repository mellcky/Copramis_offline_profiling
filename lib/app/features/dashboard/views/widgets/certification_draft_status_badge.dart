import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class CertificationDraftStatusBadge extends StatelessWidget {
  const CertificationDraftStatusBadge({
    required this.status,
    this.compact = true,
    super.key,
  });

  final String status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (color, icon, label) = switch (status) {
      'APPLIED' => (AppColors.success, Icons.check_circle, 'Synced'),
      'PENDING' || 'CLASSIFIED' => (AppTheme.primary, Icons.sync, 'Processing'),
      'REJECTED' => (AppColors.destructive, Icons.error_outline, 'Rejected'),
      'NEEDS REVIEW' => (AppColors.success, Icons.check_circle, 'Synced'),
      'FAILED' => (
        AppColors.destructive,
        Icons.error_outline,
        'Processing issue',
      ),
      'RETRY' => (AppTheme.warning, Icons.refresh_outlined, 'Waiting to retry'),
      'READY TO SYNC' => (
        AppTheme.warning,
        Icons.cloud_upload_outlined,
        'Ready',
      ),
      _ => (AppTheme.warning, Icons.cloud_upload_outlined, 'Draft'),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: compact ? 6 : 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

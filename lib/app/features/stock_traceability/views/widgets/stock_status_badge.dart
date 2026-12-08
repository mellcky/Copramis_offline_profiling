import 'package:material_ui/material_ui.dart';

import '../../../../core/services/database/database_constants.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';

class StockStatusBadge extends StatelessWidget {
  const StockStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final meta = _statusMeta(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: meta.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(meta.icon, color: meta.color, size: 13),
          const SizedBox(width: 4),
          Text(
            meta.label,
            style: TextStyle(
              color: meta.color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  _StatusMeta _statusMeta(String status) {
    return switch (status) {
      SyncStatus.draft => const _StatusMeta(
        label: 'Draft',
        icon: Icons.edit_outlined,
        color: AppTheme.textSecondary,
      ),
      SyncStatus.synced => const _StatusMeta(
        label: 'Synced',
        icon: Icons.check_circle,
        color: AppColors.success,
      ),
      SyncStatus.error => const _StatusMeta(
        label: 'Failed',
        icon: Icons.error_outline,
        color: AppColors.destructive,
      ),
      SyncStatus.syncing => const _StatusMeta(
        label: 'Syncing',
        icon: Icons.sync,
        color: AppColors.info,
      ),
      _ => const _StatusMeta(
        label: 'Pending',
        icon: Icons.cloud_upload_outlined,
        color: AppTheme.warning,
      ),
    };
  }
}

class _StatusMeta {
  const _StatusMeta({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;
}

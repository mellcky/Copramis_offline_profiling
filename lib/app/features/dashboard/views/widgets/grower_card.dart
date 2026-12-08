import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import '../../providers/dashboard_providers.dart';

/// A sleek card displaying a registered grower's summary info
class GrowerCard extends StatelessWidget {
  final GrowerSummary grower;
  final VoidCallback? onTap;

  const GrowerCard({super.key, required this.grower, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar with initials
            _buildAvatar(),
            const SizedBox(width: 14),
            // Main info
            Expanded(child: _buildInfo()),
            // Sync status badge
            _buildSyncBadge(),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primary.withValues(alpha: 0.8), AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Text(
          grower.initials,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Name
        Text(
          grower.fullName,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        // Phone
        Row(
          children: [
            Icon(Icons.phone_outlined, size: 13, color: Colors.grey.shade500),
            const SizedBox(width: 4),
            Text(
              grower.phoneNumber,
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        // Farm count + date
        Row(
          children: [
            Icon(Icons.grass_outlined, size: 13, color: Colors.grey.shade500),
            const SizedBox(width: 4),
            Text(
              '${grower.farmCount} farm${grower.farmCount != 1 ? 's' : ''}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
            const SizedBox(width: 10),
            Icon(Icons.access_time, size: 13, color: Colors.grey.shade400),
            const SizedBox(width: 3),
            Text(
              _formatDate(grower.createdAt),
              style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSyncBadge() {
    final isSynced = grower.syncStatus == 'SYNCED';
    final isSyncing = grower.syncStatus == 'SYNCING';
    final isError = grower.syncStatus == 'ERROR';

    final Color color;
    final IconData icon;
    final String label;

    if (isSynced) {
      color = AppColors.success;
      icon = Icons.check_circle;
      label = 'Synced';
    } else if (isSyncing) {
      color = AppColors.primary;
      icon = Icons.sync;
      label = 'Syncing';
    } else if (isError) {
      color = AppColors.destructive;
      icon = Icons.error_outline;
      label = 'Failed';
    } else {
      // PENDING
      color = AppTheme.warning;
      icon = Icons.cloud_upload_outlined;
      label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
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
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';

      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return '';
    }
  }
}

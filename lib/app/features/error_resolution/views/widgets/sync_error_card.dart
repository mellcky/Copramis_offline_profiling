import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';

/// Card for a sync-failed registration, styled consistently with [GrowerCard].
/// Tapping the card navigates to the fix page where the error detail is shown.
class SyncErrorCard extends StatelessWidget {
  final Map<String, dynamic> registration;

  /// Called when the user taps the card.
  final VoidCallback? onFix;

  const SyncErrorCard({super.key, required this.registration, this.onFix});

  String get _fullName {
    final first = registration['first_name'] as String? ?? '';
    final last = registration['last_name'] as String? ?? '';
    return '$first $last'.trim().isEmpty
        ? 'Unknown Grower'
        : '$first $last'.trim();
  }

  String get _initials {
    final first = registration['first_name'] as String? ?? '';
    final last = registration['last_name'] as String? ?? '';
    final f = first.isNotEmpty ? first[0].toUpperCase() : '';
    final l = last.isNotEmpty ? last[0].toUpperCase() : '';
    return '$f$l'.isEmpty ? '?' : '$f$l';
  }

  String get _phone => registration['phone_number'] as String? ?? '—';

  int get _farmCount => (registration['farm_count'] as int?) ?? 0;

  String get _createdAt => registration['created_at'] as String? ?? '';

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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onFix,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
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
            // Avatar with gradient
            _buildAvatar(),
            const SizedBox(width: 14),
            // Main info
            Expanded(child: _buildInfo()),
            // Failed badge
            _buildFailedBadge(),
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
          colors: [
            AppColors.destructive.withValues(alpha: 0.8),
            AppColors.destructive,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Text(
          _initials,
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
    final dateLabel = _formatDate(_createdAt);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _fullName,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.phone_outlined, size: 13, color: Colors.grey.shade500),
            const SizedBox(width: 4),
            Text(
              _phone,
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Icon(Icons.grass_outlined, size: 13, color: Colors.grey.shade500),
            const SizedBox(width: 4),
            Text(
              '$_farmCount farm${_farmCount != 1 ? 's' : ''}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
            if (dateLabel.isNotEmpty) ...[
              const SizedBox(width: 10),
              Icon(Icons.access_time, size: 13, color: Colors.grey.shade400),
              const SizedBox(width: 3),
              Text(
                dateLabel,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildFailedBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.destructive.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 14, color: AppColors.destructive),
          const SizedBox(width: 4),
          Text(
            'Failed',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.destructive,
            ),
          ),
        ],
      ),
    );
  }
}

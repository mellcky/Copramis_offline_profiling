import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/features/dashboard/views/widgets/certification_draft_status_badge.dart';
import 'package:copramis_tool/app/features/stock_traceability/views/widgets/stock_context_menu.dart';
import 'package:material_ui/material_ui.dart';

class CertificationDraftCard extends StatelessWidget {
  const CertificationDraftCard({
    required this.draft,
    required this.onView,
    required this.onEdit,
    super.key,
  });

  final Map<String, dynamic> draft;
  final VoidCallback onView;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final payload = draft['payload'] as Map<String, dynamic>? ?? const {};
    final party = payload['party'] as Map<String, dynamic>?;
    final account = payload['account'] as Map<String, dynamic>?;
    final name = party?['legalName']?.toString().trim();
    final accountName = [
      account?['firstName'],
      account?['lastName'],
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(' ');
    final displayName = name?.isNotEmpty == true
        ? name!
        : accountName.isNotEmpty
        ? accountName
        : 'New application';
    final status = (draft['status']?.toString() ?? 'DRAFT').replaceAll(
      '_',
      ' ',
    );
    final isDraft = draft['status'] == 'DRAFT';
    final isReady = draft['status'] == 'READY_TO_SYNC';
    final isRejected = draft['status'] == 'REJECTED';
    final phone =
        party?['phoneNumber']?.toString() ??
        account?['phone']?.toString() ??
        'No phone number';
    final farmCount =
        ((payload['producer'] as Map?)?['farms'] as List?)?.length ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: .15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Avatar(initials: _initials(displayName)),
          const SizedBox(width: 14),
          Expanded(
            child: _DraftSummary(
              name: displayName,
              phone: phone,
              isWarehouse: draft['registration_type'] == 'WAREHOUSE_OWNER',
              farmCount: farmCount,
              updatedAt: draft['updated_at']?.toString(),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              CertificationDraftStatusBadge(status: status),
              const SizedBox(height: 8),
              StockContextMenu(
                actions: [
                  StockMenuAction(
                    label: 'View details',
                    icon: Icons.visibility_outlined,
                    onTap: onView,
                  ),
                  if (isDraft || isReady || isRejected)
                    StockMenuAction(
                      label: isDraft
                          ? 'Continue editing'
                          : isRejected
                          ? 'Edit and correct'
                          : 'Edit',
                      icon: Icons.edit_outlined,
                      onTap: onEdit,
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _initials(String value) => value
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join()
      .padRight(1, '?');
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials});
  final String initials;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [AppTheme.primary.withValues(alpha: .8), AppTheme.primary],
      ),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      initials,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _DraftSummary extends StatelessWidget {
  const _DraftSummary({
    required this.name,
    required this.phone,
    required this.isWarehouse,
    required this.farmCount,
    required this.updatedAt,
  });
  final String name;
  final String phone;
  final bool isWarehouse;
  final int farmCount;
  final String? updatedAt;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      const SizedBox(height: 4),
      _MetaRow(icon: Icons.phone_outlined, text: phone),
      const SizedBox(height: 3),
      Row(
        children: [
          Expanded(
            child: _MetaRow(
              icon: isWarehouse
                  ? Icons.warehouse_outlined
                  : Icons.grass_outlined,
              text: isWarehouse
                  ? 'Warehouse owner'
                  : '$farmCount farm${farmCount == 1 ? '' : 's'}',
            ),
          ),
          const SizedBox(width: 8),
          _MetaRow(
            icon: Icons.access_time,
            text: _formatTime(updatedAt),
            compact: true,
          ),
        ],
      ),
    ],
  );

  static String _formatTime(String? value) {
    final date = value == null ? null : DateTime.tryParse(value);
    if (date == null) return 'Just now';
    final difference = DateTime.now().difference(date.toLocal());
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.text,
    this.compact = false,
  });
  final IconData icon;
  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        icon,
        size: 13,
        color: compact ? Colors.grey.shade400 : Colors.grey.shade500,
      ),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: compact ? 11 : 12,
            color: compact ? Colors.grey.shade400 : Colors.grey.shade500,
          ),
        ),
      ),
    ],
  );
}

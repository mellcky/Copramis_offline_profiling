import 'package:material_ui/material_ui.dart';

import '../../../../core/services/database/database_constants.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';
import '../../../../shared/widgets/modals/modal_sheet.dart';
import '../../models/stock_models.dart';
import 'stock_context_menu.dart';
import 'stock_status_badge.dart';
import 'stock_submission_details_sheet.dart';

class StockSubmissionCard extends StatelessWidget {
  const StockSubmissionCard({
    super.key,
    required this.item,
    this.onEdit,
    this.onDiscard,
  });

  final StockSubmissionSummary item;
  final VoidCallback? onEdit;
  final VoidCallback? onDiscard;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GrowerAvatar(name: item.growerName),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.eventName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.growerName?.trim().isNotEmpty == true
                    ? item.growerName!
                    : 'Grower unavailable',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 9),
              Text(
                '${_date(item.eventDate)} • ${item.traceCode ?? 'No trace code'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            StockStatusBadge(status: item.syncStatus),
            const SizedBox(height: 8),
            StockContextMenu(actions: _actions(context)),
          ],
        ),
      ],
    ),
  );

  List<StockMenuAction> _actions(BuildContext context) => [
    StockMenuAction(
      label: 'View details',
      icon: Icons.visibility_outlined,
      onTap: () => showCustomBottomSheet(
        context: context,
        child: StockSubmissionDetailsSheet(item: item),
      ),
    ),
    if (onEdit != null)
      StockMenuAction(
        label: item.syncStatus == SyncStatus.draft
            ? 'Continue editing'
            : 'Edit',
        icon: Icons.edit_outlined,
        onTap: onEdit!,
      ),
    if (onDiscard != null)
      StockMenuAction(
        label: 'Discard draft',
        icon: Icons.delete_outline,
        destructive: true,
        onTap: onDiscard!,
      ),
  ];

  static String _date(String value) => value.split('T').first;
}

class _GrowerAvatar extends StatelessWidget {
  const _GrowerAvatar({this.name});
  final String? name;

  @override
  Widget build(BuildContext context) {
    final initial = name?.trim().isNotEmpty == true
        ? name!.trim()[0].toUpperCase()
        : '?';
    return CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.primary.withValues(alpha: .12),
      child: Text(
        initial,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

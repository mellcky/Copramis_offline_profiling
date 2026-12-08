import 'package:material_ui/material_ui.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';
import '../../models/stock_models.dart';
import 'stock_status_badge.dart';

const stockDetailsBodyStyle = TextStyle(
  fontSize: 13,
  height: 1.4,
  color: AppTheme.textSecondary,
);

class StockDetailsHeader extends StatelessWidget {
  const StockDetailsHeader({super.key, required this.item});
  final StockSubmissionSummary item;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.eventName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              item.growerName?.trim().isNotEmpty == true
                  ? item.growerName!
                  : 'Grower unavailable',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
      StockStatusBadge(status: item.syncStatus),
    ],
  );
}

class StockDetailsFacts extends StatelessWidget {
  const StockDetailsFacts({super.key, required this.item});
  final StockSubmissionSummary item;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Expanded(
          child: _Fact(
            icon: Icons.qr_code_2_outlined,
            label: 'Trace code',
            value: item.traceCode ?? 'Not available',
          ),
        ),
        Container(width: 1, height: 38, color: AppColors.border),
        Expanded(
          child: _Fact(
            icon: Icons.calendar_today_outlined,
            label: 'Event date',
            value: item.eventDate.split('T').first,
          ),
        ),
      ],
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class StockDetailsSectionCard extends StatelessWidget {
  const StockDetailsSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.color,
  });
  final String title;
  final IconData icon;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final shade = color ?? AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: shade),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class StockDetailsAnswerRow extends StatelessWidget {
  const StockDetailsAnswerRow({
    super.key,
    required this.label,
    required this.value,
  });
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}

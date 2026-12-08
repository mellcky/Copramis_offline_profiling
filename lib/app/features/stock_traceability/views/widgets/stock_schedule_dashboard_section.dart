import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/internet_status_stream_provider.dart';
import '../../../../core/services/navigation/app_router.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';
import '../../models/stock_schedule_models.dart';
import '../../providers/stock_schedule_providers.dart';
import 'stock_schedule_card.dart';

class StockScheduleDashboardSection extends ConsumerWidget {
  const StockScheduleDashboardSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = ref.watch(nextStockScheduleProvider);
    final hasInternet = ref.watch(hasInternetConnectionProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Visit Schedule',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => context.push(Routes.stockScheduleList),
              child: const Text(
                'View all',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (entry == null)
          _EmptySchedulePanel(hasInternet: hasInternet)
        else
          _SchedulePanel(entry: entry, hasInternet: hasInternet),
      ],
    );
  }
}

class _SchedulePanel extends StatelessWidget {
  const _SchedulePanel({required this.entry, required this.hasInternet});

  final StockScheduleEntry entry;
  final bool hasInternet;

  @override
  Widget build(BuildContext context) {
    final status = stockScheduleStatusLabel(entry, DateTime.now());
    return InkWell(
      onTap: () => context.push(Routes.stockScheduleDetails, extra: entry.id),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 46,
                  decoration: BoxDecoration(
                    color: status == 'Today'
                        ? AppColors.success
                        : AppColors.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatScheduleDate(entry.plannedDate),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          StockScheduleStatusChip(status: status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${entry.plannedGrowers} planned growers',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textHint,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _ScheduleActionChip(
                  icon: Icons.play_arrow_rounded,
                  label: 'Start tracing',
                  onTap: () => context.push(Routes.stockTracing),
                  filled: true,
                ),
                const SizedBox(width: 8),
                _ScheduleActionChip(
                  icon: Icons.add_rounded,
                  label: 'New plan',
                  onTap: hasInternet
                      ? () => context.push(Routes.stockScheduleCreate)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySchedulePanel extends StatelessWidget {
  const _EmptySchedulePanel({required this.hasInternet});

  final bool hasInternet;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.muted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: AppColors.primary,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No visit planned',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasInternet
                      ? 'Create an online schedule before field work.'
                      : 'Planning requires internet. Crop tracing still works offline.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 10),
                _ScheduleActionChip(
                  icon: Icons.add_rounded,
                  label: 'Create schedule',
                  onTap: hasInternet
                      ? () => context.push(Routes.stockScheduleCreate)
                      : null,
                  filled: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleActionChip extends StatelessWidget {
  const _ScheduleActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final foreground = filled
        ? Colors.white
        : enabled
        ? AppColors.primary
        : Colors.grey.shade500;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: filled
              ? (enabled ? AppColors.primary : Colors.grey.shade300)
              : AppColors.primary.withValues(alpha: enabled ? 0.08 : 0.03),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

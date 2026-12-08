import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/navigation/app_router.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';
import '../../models/stock_schedule_models.dart';
import '../../providers/stock_schedule_providers.dart';
import '../widgets/stock_schedule_card.dart';

class StockScheduleListPage extends ConsumerStatefulWidget {
  const StockScheduleListPage({super.key});

  @override
  ConsumerState<StockScheduleListPage> createState() =>
      _StockScheduleListPageState();
}

class _StockScheduleListPageState extends ConsumerState<StockScheduleListPage> {
  StockScheduleFilter _filter = StockScheduleFilter.today;

  @override
  Widget build(BuildContext context) {
    final schedules = ref.watch(stockScheduleProvider);
    final filtered = _filteredSchedules(schedules);

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(
        title: const Text(
          'Visit Schedule',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Create schedule',
            onPressed: () => context.push(Routes.stockScheduleCreate),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: _ScheduleFilterBar(
                selected: _filter,
                onChanged: (value) => setState(() => _filter = value),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? _EmptyScheduleList(filter: _filter)
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final entry = filtered[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: StockScheduleCard(
                            entry: entry,
                            onTap: () => context.push(
                              Routes.stockScheduleDetails,
                              extra: entry.id,
                            ),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppTheme.textHint,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<StockScheduleEntry> _filteredSchedules(
    List<StockScheduleEntry> schedules,
  ) {
    final now = DateTime.now();
    final filtered = schedules.where((entry) {
      return switch (_filter) {
        StockScheduleFilter.today => isTodaySchedule(entry, now),
        StockScheduleFilter.upcoming => isUpcomingSchedule(entry, now),
        StockScheduleFilter.past => isPastSchedule(entry, now),
      };
    }).toList();
    filtered.sort((a, b) => a.plannedDate.compareTo(b.plannedDate));
    return filtered;
  }
}

class _ScheduleFilterBar extends StatelessWidget {
  const _ScheduleFilterBar({required this.selected, required this.onChanged});

  final StockScheduleFilter selected;
  final ValueChanged<StockScheduleFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: StockScheduleFilter.values.map((filter) {
          final isSelected = selected == filter;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(filter),
              borderRadius: BorderRadius.circular(11),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  _label(filter),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _label(StockScheduleFilter filter) {
    return switch (filter) {
      StockScheduleFilter.today => 'Today',
      StockScheduleFilter.upcoming => 'Upcoming',
      StockScheduleFilter.past => 'Past',
    };
  }
}

class _EmptyScheduleList extends StatelessWidget {
  const _EmptyScheduleList({required this.filter});

  final StockScheduleFilter filter;

  @override
  Widget build(BuildContext context) {
    final title = switch (filter) {
      StockScheduleFilter.today => 'No visits today',
      StockScheduleFilter.upcoming => 'No upcoming visits',
      StockScheduleFilter.past => 'No past visits',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy_outlined,
              size: 56,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create an online schedule before field work.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

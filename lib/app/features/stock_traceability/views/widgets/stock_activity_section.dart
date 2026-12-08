import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/stock_traceability_providers.dart';
import 'stock_activity_selector.dart';
import 'stock_form_section.dart';
import 'stock_load_error.dart';

class StockActivitySection extends ConsumerWidget {
  const StockActivitySection({
    super.key,
    required this.eventTypeId,
    required this.selectedActivityId,
    required this.selectedMethodIds,
    required this.onActivityChanged,
    required this.onMethodChanged,
  });

  final String eventTypeId;
  final String? selectedActivityId;
  final Set<String> selectedMethodIds;
  final ValueChanged<String?> onActivityChanged;
  final ValueChanged<String> onMethodChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(stockActivitiesProvider(eventTypeId));
    return activities.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => StockLoadError(
        message: error.toString(),
        onRetry: () => ref.invalidate(stockActivitiesProvider(eventTypeId)),
      ),
      data: (items) => StockFormSection(
        title: 'Activities and operation methods',
        icon: Icons.construction_outlined,
        children: [
          StockActivitySelector(
            activities: items,
            selectedActivityId: selectedActivityId,
            selectedMethodIds: selectedMethodIds,
            onActivityChanged: onActivityChanged,
            onMethodChanged: onMethodChanged,
          ),
        ],
      ),
    );
  }
}

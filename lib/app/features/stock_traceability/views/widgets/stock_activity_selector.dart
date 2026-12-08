import 'package:material_ui/material_ui.dart';

import '../../../../core/themes/app_colors.dart';
import '../../models/stock_models.dart';
import 'stock_field_decoration.dart';

class StockActivitySelector extends StatelessWidget {
  const StockActivitySelector({
    super.key,
    required this.activities,
    required this.selectedActivityId,
    required this.selectedMethodIds,
    required this.onActivityChanged,
    required this.onMethodChanged,
  });

  final List<StockActivity> activities;
  final String? selectedActivityId;
  final Set<String> selectedMethodIds;
  final ValueChanged<String?> onActivityChanged;
  final ValueChanged<String> onMethodChanged;

  @override
  Widget build(BuildContext context) {
    final activity = _selectedActivity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: selectedActivityId,
          isExpanded: true,
          decoration: stockFieldDecoration(context, 'Activity'),
          items: activities
              .map(
                (item) => DropdownMenuItem(
                  value: item.id,
                  child: Text(item.activityName),
                ),
              )
              .toList(),
          onChanged: onActivityChanged,
          validator: (value) => value == null ? 'Select an activity' : null,
        ),
        if (activity != null && activity.methods.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'Operation methods',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: activity.methods.map((method) {
              final isSelected = selectedMethodIds.contains(method.id);
              return FilterChip(
                avatar: Checkbox(
                  value: isSelected,
                  onChanged: (_) => onMethodChanged(method.id),
                  activeColor: AppColors.primary,
                ),
                label: Text(method.methodName),
                selected: isSelected,
                showCheckmark: false,
                selectedColor: AppColors.primary.withValues(alpha: 0.14),
                onSelected: (_) => onMethodChanged(method.id),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  StockActivity? get _selectedActivity {
    for (final item in activities) {
      if (item.id == selectedActivityId) return item;
    }
    return null;
  }
}

/// Saved Farms List Widget
/// Modern chip-based display with expand/collapse
library;

import 'package:material_ui/material_ui.dart';
import '../../../../core/themes/app_theme.dart';
import '../../../../shared/widgets/modals/confirmation_dialog.dart';
import 'saved_farm_model.dart';

/// Modern chip-based saved farms widget
class SavedFarmsList extends StatefulWidget {
  final List<SavedFarm> farms;
  final ValueChanged<int>? onEdit;
  final ValueChanged<int>? onDelete;

  const SavedFarmsList({
    required this.farms,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  @override
  State<SavedFarmsList> createState() => _SavedFarmsListState();
}

class _SavedFarmsListState extends State<SavedFarmsList> {
  int? _expandedIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            Icon(Icons.agriculture, color: AppTheme.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              'Saved Farms (${widget.farms.length})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Modern Chip Layout
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.farms.asMap().entries.map((entry) {
            final index = entry.key;
            final farm = entry.value;
            final isExpanded = _expandedIndex == index;

            return SizedBox(
              width: isExpanded ? double.infinity : null,
              child: Material(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => setState(() {
                    _expandedIndex = isExpanded ? null : index;
                  }),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isExpanded
                            ? AppTheme.primary
                            : Colors.green.shade200,
                        width: isExpanded ? 2 : 1,
                      ),
                    ),
                    child: isExpanded
                        ? _buildExpandedView(farm, index)
                        : _buildCollapsedView(index),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCollapsedView(int index) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'Farm ${index + 1}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Icon(Icons.expand_more, size: 16, color: Colors.grey[600]),
      ],
    );
  }

  Widget _buildExpandedView(SavedFarm farm, int index) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with badge
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Farm ${index + 1}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            Icon(Icons.expand_less, size: 16, color: Colors.grey[600]),
          ],
        ),
        const SizedBox(height: 12),

        // Farm details
        _buildDetailRow(
          Icons.straighten,
          '${farm.totalFarmSize} ${farm.sizeUnit}',
        ),
        _buildDetailRow(Icons.grass, '${farm.cultivatedArea} cultivated'),
        _buildDetailRow(Icons.home_work, farm.landOwnership),
        _buildDetailRow(Icons.agriculture, farm.farmingType),
        if (farm.crops.isNotEmpty)
          _buildDetailRow(
            Icons.eco,
            farm.crops.map((c) => c.cropName).join(', '),
          ),
        if (farm.boundary.isNotEmpty)
          _buildDetailRow(Icons.map, '${farm.boundary.length} boundary points'),
        const SizedBox(height: 12),

        // Action buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              onPressed: () => widget.onEdit?.call(index),
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Edit'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () => _confirmDelete(index),
              icon: const Icon(Icons.delete, size: 16),
              label: const Text('Delete'),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(int index) async {
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Delete farm?',
      message: 'Farm ${index + 1} and its captured details will be removed.',
      confirmLabel: 'Delete',
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    widget.onDelete?.call(index);
  }
}

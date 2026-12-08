import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/shared/widgets/forms/shake_widget.dart';
import '../../providers/registration_data_providers.dart';

/// Reusable location selector widget with Ward and Village dropdowns
class LocationSelector extends ConsumerStatefulWidget {
  final String? selectedWardId;
  final String? selectedVillageId;
  final Function(String? wardId, String? wardName) onWardChanged;
  final Function(String? villageId, String? villageName) onVillageChanged;
  final bool isRequired;
  final String? wardLabel;
  final String? villageLabel;

  /// When non-null, shows a red error below the Ward dropdown.
  final String? wardError;

  /// When non-null, shows a red error below the Village dropdown.
  final String? villageError;

  const LocationSelector({
    super.key,
    this.selectedWardId,
    this.selectedVillageId,
    required this.onWardChanged,
    required this.onVillageChanged,
    this.isRequired = false,
    this.wardLabel,
    this.villageLabel,
    this.wardError,
    this.villageError,
  });

  @override
  ConsumerState<LocationSelector> createState() => _LocationSelectorState();
}

class _LocationSelectorState extends ConsumerState<LocationSelector> {
  String? _internalWardId;
  String? _internalVillageId;

  @override
  void initState() {
    super.initState();
    _internalWardId = widget.selectedWardId;
    _internalVillageId = widget.selectedVillageId;
  }

  @override
  void didUpdateWidget(covariant LocationSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedWardId != oldWidget.selectedWardId ||
        widget.selectedVillageId != oldWidget.selectedVillageId) {
      _internalWardId = widget.selectedWardId;
      _internalVillageId = widget.selectedVillageId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final wardsAsync = ref.watch(wardsProvider);
    final villagesAsync = ref.watch(villagesByWardProvider(_internalWardId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ward Dropdown
        wardsAsync.when(
          data: (wards) {
            if (wards.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.warning.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: AppTheme.warning, size: 20),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'No wards available. Please sync data first.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return ShakeWidget(
              errorText: widget.wardError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownMenu<String>(
                    initialSelection: _internalWardId,
                    expandedInsets: EdgeInsets.zero,
                    label: Text(
                      widget.wardLabel ??
                          'Ward ${widget.isRequired ? "*" : ""}',
                    ),
                    hintText: 'Select ward',
                    leadingIcon: const Icon(
                      Icons.location_city_outlined,
                      size: 20,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontWeight: FontWeight.w400,
                    ),
                    inputDecorationTheme: InputDecorationTheme(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: widget.wardError != null
                              ? Colors.red
                              : Colors.grey.shade300,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: widget.wardError != null
                              ? Colors.red
                              : Colors.grey.shade300,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppTheme.primary,
                          width: 2,
                        ),
                      ),
                    ),
                    menuStyle: MenuStyle(
                      backgroundColor: WidgetStateProperty.all(Colors.white),
                      shape: WidgetStateProperty.all(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      elevation: WidgetStateProperty.all(4),
                      padding: WidgetStateProperty.all(
                        const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                    menuHeight: 300,
                    dropdownMenuEntries: wards.map((ward) {
                      return DropdownMenuEntry<String>(
                        value: ward.serverId,
                        label: ward.name,
                      );
                    }).toList(),
                    onSelected: (wardId) {
                      setState(() {
                        _internalWardId = wardId;
                        _internalVillageId = null;
                      });
                      final wardName = wards
                          .firstWhere((w) => w.serverId == wardId)
                          .name;
                      widget.onWardChanged(wardId, wardName);
                      widget.onVillageChanged(null, null);
                    },
                  ),
                  if (widget.wardError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 16),
                      child: Text(
                        widget.wardError!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
          loading: () => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('Loading wards...'),
              ],
            ),
          ),
          error: (error, stack) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppTheme.error,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Error loading wards: $error',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Village Dropdown
        villagesAsync.when(
          data: (villages) {
            if (_internalWardId == null) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.grey, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Please select a ward first',
                        style: TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              );
            }

            if (villages.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.warning.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: AppTheme.warning, size: 20),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'No villages available for selected ward',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return ShakeWidget(
              errorText: widget.villageError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownMenu<String>(
                    initialSelection: _internalVillageId,
                    expandedInsets: EdgeInsets.zero,
                    label: Text(
                      widget.villageLabel ??
                          'Village ${widget.isRequired ? "*" : ""}',
                    ),
                    hintText: 'Select village',
                    leadingIcon: const Icon(Icons.place_outlined, size: 20),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontWeight: FontWeight.w400,
                    ),
                    inputDecorationTheme: InputDecorationTheme(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: widget.villageError != null
                              ? Colors.red
                              : Colors.grey.shade300,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: widget.villageError != null
                              ? Colors.red
                              : Colors.grey.shade300,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppTheme.primary,
                          width: 2,
                        ),
                      ),
                    ),
                    menuStyle: MenuStyle(
                      backgroundColor: WidgetStateProperty.all(Colors.white),
                      shape: WidgetStateProperty.all(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      elevation: WidgetStateProperty.all(4),
                      padding: WidgetStateProperty.all(
                        const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                    menuHeight: 300,
                    dropdownMenuEntries: villages.map((village) {
                      return DropdownMenuEntry<String>(
                        value: village.serverId,
                        label: village.name,
                      );
                    }).toList(),
                    onSelected: (villageId) {
                      setState(() => _internalVillageId = villageId);
                      final villageName = villages
                          .firstWhere((v) => v.serverId == villageId)
                          .name;
                      widget.onVillageChanged(villageId, villageName);
                    },
                  ),
                  if (widget.villageError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 16),
                      child: Text(
                        widget.villageError!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
          loading: () => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('Loading villages...'),
              ],
            ),
          ),
          error: (error, stack) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppTheme.error,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Error loading villages: $error',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Crops Selection Field Widget
/// Multi-select dropdown backed by local DB, using the shared MultiSelectDropdownField.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copramis_tool/app/core/models/sync/sync_models.dart';
import 'package:copramis_tool/app/core/providers/data_providers.dart'
    as core_data;
import 'package:copramis_tool/app/shared/widgets/forms/standard_dropdown_menu.dart';
import 'package:copramis_tool/app/shared/widgets/forms/multi_select_dropdown_field.dart';

/// Crop UI model – kept here as it is referenced across the farm feature.
class Crop {
  final String cropId;
  final String cropName;
  const Crop({required this.cropId, required this.cropName});

  factory Crop.fromModel(CropModel model) =>
      Crop(cropId: model.serverId, cropName: model.commonName);
}

/// Loads synced crops from local DB via [cropsProvider] and presents a
/// [MultiSelectDropdownField].  Using a Riverpod provider means that calling
/// `ref.invalidate(core_data.cropsProvider)` after a sync automatically
/// refreshes the dropdown without requiring a hot-restart or widget recreation.
class CropsSelectionField extends ConsumerWidget {
  final List<Crop> selectedCrops;
  final ValueChanged<List<Crop>> onCropsChanged;

  /// When non-null, shows a red border and error text below the field.
  final String? errorText;

  const CropsSelectionField({
    this.selectedCrops = const [],
    required this.onCropsChanged,
    this.errorText,
    super.key,
  });

  List<String> get _selectedValues =>
      selectedCrops.map((c) => c.cropId).toList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cropsAsync = ref.watch(core_data.cropsProvider);

    return cropsAsync.when(
      data: (models) {
        final options = models
            .map((m) => DropdownOption(value: m.serverId, label: m.commonName))
            .toList();
        return MultiSelectDropdownField(
          label: 'Crops',
          hintText: 'Select crops',
          options: options,
          selectedValues: _selectedValues,
          onChanged: (values) {
            final crops = values.map((id) {
              final opt = options.firstWhere((o) => o.value == id);
              return Crop(cropId: opt.value, cropName: opt.label);
            }).toList();
            onCropsChanged(crops);
          },
          isLoading: false,
          errorText: errorText,
        );
      },
      loading: () => MultiSelectDropdownField(
        label: 'Crops',
        hintText: 'Select crops',
        options: const [],
        selectedValues: _selectedValues,
        onChanged: (_) {},
        isLoading: true,
        errorText: errorText,
      ),
      error: (_, _) => MultiSelectDropdownField(
        label: 'Crops',
        hintText: 'Select crops',
        options: const [],
        selectedValues: _selectedValues,
        onChanged: (_) {},
        isLoading: false,
        errorText: errorText,
      ),
    );
  }
}

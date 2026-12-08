import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/shared/widgets/forms/standard_dropdown_menu.dart';
import '../../models/farm_dropdown_options.dart';

/// Land information dropdown fields with soil tested toggle
class LandInfoFields extends StatelessWidget {
  final String? selectedLandOwnership;
  final String? selectedLandUse;
  final String? selectedSoilType;
  final String? selectedFarmingType;
  final bool soilTested;
  final ValueChanged<String?> onLandOwnershipChanged;
  final ValueChanged<String?> onLandUseChanged;
  final ValueChanged<String?> onSoilTypeChanged;
  final ValueChanged<String?> onFarmingTypeChanged;
  final ValueChanged<bool> onSoilTestedChanged;
  final String? landOwnershipError;
  final String? landUseError;
  final String? soilTypeError;
  final String? farmingTypeError;

  const LandInfoFields({
    required this.selectedLandOwnership,
    required this.selectedLandUse,
    required this.selectedSoilType,
    required this.selectedFarmingType,
    required this.soilTested,
    required this.onLandOwnershipChanged,
    required this.onLandUseChanged,
    required this.onSoilTypeChanged,
    required this.onFarmingTypeChanged,
    required this.onSoilTestedChanged,
    this.landOwnershipError,
    this.landUseError,
    this.soilTypeError,
    this.farmingTypeError,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        StandardDropdownMenu(
          label: 'Land Ownership',
          hintText: 'Select Land Ownership',
          initialSelection: selectedLandOwnership,
          options: FarmDropdownOptions.landOwnership,
          onSelected: onLandOwnershipChanged,
          errorText: landOwnershipError,
        ),
        const SizedBox(height: 16),
        StandardDropdownMenu(
          label: 'Current Land Use',
          hintText: 'Select Current Land Use',
          initialSelection: selectedLandUse,
          options: FarmDropdownOptions.currentLandUse,
          onSelected: onLandUseChanged,
          errorText: landUseError,
        ),
        const SizedBox(height: 16),
        StandardDropdownMenu(
          label: 'Soil Type',
          hintText: 'Select Soil Type',
          initialSelection: selectedSoilType,
          options: FarmDropdownOptions.soilTypes,
          onSelected: onSoilTypeChanged,
          errorText: soilTypeError,
        ),
        const SizedBox(height: 16),
        StandardDropdownMenu(
          label: 'Farming Type',
          hintText: 'Select Farming Type',
          initialSelection: selectedFarmingType,
          options: FarmDropdownOptions.farmingTypes,
          onSelected: onFarmingTypeChanged,
          errorText: farmingTypeError,
        ),
        const SizedBox(height: 16),
        _buildSoilTestedToggle(context),
      ],
    );
  }

  Widget _buildSoilTestedToggle(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Soil Tested',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
          ),
          Switch.adaptive(
            value: soilTested,
            onChanged: onSoilTestedChanged,
            activeTrackColor: Theme.of(context).colorScheme.primary,
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/standard_dropdown_menu.dart';
import 'package:copramis_tool/app/core/utils/validators/numeric_validator.dart';
import '../../models/farm_dropdown_options.dart';

/// Farm size input fields
class FarmSizeFields extends StatelessWidget {
  final TextEditingController totalFarmSizeController;
  final TextEditingController cultivatedAreaController;
  final String? selectedSizeUnit;
  final ValueChanged<String?> onSizeUnitChanged;
  final String? sizeUnitError;

  const FarmSizeFields({
    required this.totalFarmSizeController,
    required this.cultivatedAreaController,
    required this.selectedSizeUnit,
    required this.onSizeUnitChanged,
    this.sizeUnitError,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CustomTextField(
          controller: totalFarmSizeController,
          labelText: 'Total Farm Size',
          hintText: 'Enter size',
          keyboardType: TextInputType.number,
          validator: (v) =>
              validateNumeric(v, label: 'Total Farm Size', min: 0.001),
        ),
        const SizedBox(height: 16),
        StandardDropdownMenu(
          label: 'Size Unit',
          hintText: 'Select unit',
          initialSelection: selectedSizeUnit,
          options: FarmDropdownOptions.sizeUnits,
          onSelected: onSizeUnitChanged,
          errorText: sizeUnitError,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: cultivatedAreaController,
          labelText: 'Cultivated Area',
          hintText: 'Enter cultivated area',
          keyboardType: TextInputType.number,
          validator: (v) =>
              validateNumeric(v, label: 'Cultivated Area', min: 0.001),
        ),
      ],
    );
  }
}

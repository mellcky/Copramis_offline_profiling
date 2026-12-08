import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/utils/validators/numeric_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/dropdown_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/required_validator.dart';

/// Farm form fields widget
class FarmFormFields extends StatelessWidget {
  final TextEditingController farmSizeController;
  final TextEditingController coconutTreesController;
  final TextEditingController farmLocationController;
  final String? selectedSizeUnit;
  final List<String> sizeUnits;
  final Function(String?) onUnitChanged;

  const FarmFormFields({
    super.key,
    required this.farmSizeController,
    required this.coconutTreesController,
    required this.farmLocationController,
    required this.selectedSizeUnit,
    required this.sizeUnits,
    required this.onUnitChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: CustomTextField(
                controller: farmSizeController,
                labelText: 'Farm Size',
                hintText: 'Enter size',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefixIcon: const Icon(Icons.crop_square, size: 20),
                validator: (v) =>
                    validateNumeric(v, label: 'Farm Size', min: 0.001),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: selectedSizeUnit,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                  fontWeight: FontWeight.w400,
                ),
                decoration: InputDecoration(
                  labelText: 'Unit',
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppTheme.primary,
                      width: 2,
                    ),
                  ),
                ),
                items: sizeUnits
                    .map(
                      (unit) =>
                          DropdownMenuItem(value: unit, child: Text(unit)),
                    )
                    .toList(),
                onChanged: onUnitChanged,
                validator: (v) => validateDropdown(v, label: 'Unit'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: coconutTreesController,
          labelText: 'Number of Coconut Trees',
          hintText: 'Enter number of trees',
          keyboardType: TextInputType.number,
          prefixIcon: const Icon(Icons.forest, size: 20),
          validator: (v) => validateNumeric(
            v,
            label: 'Coconut Trees',
            allowDecimal: false,
            min: 1,
          ),
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: farmLocationController,
          labelText: 'Farm Location/Description',
          hintText: 'e.g., Near main road, beside river',
          prefixIcon: const Icon(Icons.location_on, size: 20),
          maxLines: 2,
          validator: (v) => validateRequired(v, label: 'Farm Location'),
        ),
      ],
    );
  }
}

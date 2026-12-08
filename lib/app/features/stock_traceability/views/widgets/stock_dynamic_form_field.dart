import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/forms/custom_text_field.dart';
import '../../models/stock_models.dart';
import 'stock_field_decoration.dart';

class StockDynamicFormField extends StatelessWidget {
  const StockDynamicFormField({
    super.key,
    required this.field,
    required this.controller,
    required this.dropdownValue,
    required this.checkboxValue,
    required this.onDropdownChanged,
    required this.onCheckboxChanged,
  });

  final StockFormField field;
  final TextEditingController controller;
  final dynamic dropdownValue;
  final bool checkboxValue;
  final ValueChanged<dynamic> onDropdownChanged;
  final ValueChanged<bool> onCheckboxChanged;

  @override
  Widget build(BuildContext context) {
    final type = field.type.toLowerCase();

    if (type == 'dropdown' || type == 'select') {
      final options = _fieldOptions(field.options);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<dynamic>(
          initialValue: dropdownValue,
          isExpanded: true,
          decoration: stockFieldDecoration(context, field.label),
          items: options
              .map(
                (option) => DropdownMenuItem<dynamic>(
                  value: option.value,
                  child: Text(option.label),
                ),
              )
              .toList(),
          onChanged: onDropdownChanged,
          validator: field.required
              ? (value) {
                  if (value == null || value.toString().trim().isEmpty) {
                    return '${field.label} is required';
                  }
                  return null;
                }
              : null,
        ),
      );
    }

    if (type == 'checkbox' || type == 'boolean') {
      return CheckboxListTile(
        value: checkboxValue,
        onChanged: (value) => onCheckboxChanged(value ?? false),
        contentPadding: EdgeInsets.zero,
        title: Text(field.label),
        controlAffinity: ListTileControlAffinity.leading,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CustomTextField(
        controller: controller,
        labelText: field.label,
        maxLines: type == 'textarea' ? 5 : 1,
        keyboardType: type == 'number'
            ? const TextInputType.numberWithOptions(decimal: true)
            : type == 'textarea'
            ? TextInputType.multiline
            : TextInputType.text,
        textInputAction: type == 'textarea'
            ? TextInputAction.newline
            : TextInputAction.next,
        validator: field.required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '${field.label} is required';
                }
                return null;
              }
            : null,
      ),
    );
  }

  List<_FieldOption> _fieldOptions(dynamic options) {
    if (options is List) {
      return options.map((option) {
        if (option is Map) {
          final value =
              option['value'] ??
              option['id'] ??
              option['code'] ??
              option['name'] ??
              option['label'];
          final label =
              option['label'] ??
              option['name'] ??
              option['text'] ??
              option['description'] ??
              value;
          return _FieldOption(
            value: value?.toString() ?? '',
            label: label?.toString() ?? '',
          );
        }
        return _FieldOption(value: option.toString(), label: option.toString());
      }).toList();
    }
    if (options is Map) {
      final nested = options['options'] ?? options['items'] ?? options['data'];
      return _fieldOptions(nested);
    }
    if (options is String) {
      return options
          .split(',')
          .map((option) => option.trim())
          .where((option) => option.isNotEmpty)
          .map((option) => _FieldOption(value: option, label: option))
          .toList();
    }
    return const [];
  }
}

class _FieldOption {
  const _FieldOption({required this.value, required this.label});

  final dynamic value;
  final String label;
}

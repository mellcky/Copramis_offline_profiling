import 'dart:convert';

import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/reference_option.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/multi_select_dropdown_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/standard_dropdown_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Renders one operation ATTRIBUTE from its v2 `dataType` contract.
class OperationDynamicAttributeField extends StatefulWidget {
  const OperationDynamicAttributeField({
    super.key,
    required this.field,
    required this.controller,
    this.showErrors = false,
    this.validationTrigger = 0,
  });

  final RegistrationReferenceOption field;
  final TextEditingController controller;
  final bool showErrors;
  final int validationTrigger;

  @override
  State<OperationDynamicAttributeField> createState() =>
      _OperationDynamicAttributeFieldState();
}

class _OperationDynamicAttributeFieldState
    extends State<OperationDynamicAttributeField> {
  String get _type => widget.field.data['dataType']?.toString() ?? 'TEXT';
  bool get _required => widget.field.data['isRequired'] == true;
  String get _label => '${widget.field.label}${_required ? ' *' : ''}';

  List<DropdownOption> get _options {
    final raw = widget.field.data['fieldOptions'];
    if (raw is! List) return const [];
    return raw.map((value) {
      if (value is Map) {
        final data = Map<String, dynamic>.from(value);
        final optionValue =
            data['value'] ?? data['id'] ?? data['code'] ?? data['name'];
        final label = data['label'] ?? data['name'] ?? optionValue;
        return DropdownOption(value: '$optionValue', label: '$label');
      }
      return DropdownOption(value: '$value', label: '$value');
    }).toList();
  }

  String? _requiredText(String? value) =>
      _required && (value == null || value.trim().isEmpty)
      ? 'This field is required.'
      : null;

  @override
  Widget build(BuildContext context) => switch (_type) {
    'NUMBER' => CustomTextField(
      controller: widget.controller,
      labelText: _label,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
      ],
      validator: (value) {
        final requiredError = _requiredText(value);
        if (requiredError != null || (value ?? '').trim().isEmpty) {
          return requiredError;
        }
        return double.tryParse(value!.trim()) == null
            ? 'Enter a valid number.'
            : null;
      },
      validationTrigger: widget.validationTrigger,
    ),
    'DATE' => _DateField(
      label: _label,
      controller: widget.controller,
      required: _required,
      validationTrigger: widget.validationTrigger,
    ),
    'SELECT' => StandardDropdownMenu(
      key: ValueKey('${widget.field.id}_${widget.controller.text}'),
      label: _label,
      hintText: 'Select ${widget.field.label}',
      initialSelection: widget.controller.text.isEmpty
          ? null
          : widget.controller.text,
      options: _options,
      onSelected: (value) =>
          setState(() => widget.controller.text = value ?? ''),
      errorText:
          widget.showErrors && _required && widget.controller.text.isEmpty
          ? 'This field is required.'
          : null,
    ),
    'MULTI_SELECT' => MultiSelectDropdownField(
      label: _label,
      hintText: 'Select one or more options',
      options: _options,
      selectedValues: _selectedValues(),
      onChanged: (values) =>
          setState(() => widget.controller.text = jsonEncode(values)),
      errorText: widget.showErrors && _required && _selectedValues().isEmpty
          ? 'Select at least one option.'
          : null,
    ),
    'BOOLEAN' => _BooleanField(
      label: _label,
      value: widget.controller.text,
      onChanged: (value) => setState(() => widget.controller.text = value),
      errorText:
          widget.showErrors && _required && widget.controller.text.isEmpty
          ? 'Choose Yes or No.'
          : null,
    ),
    _ => CustomTextField(
      controller: widget.controller,
      labelText: _label,
      validator: _requiredText,
      validationTrigger: widget.validationTrigger,
    ),
  };

  List<String> _selectedValues() {
    try {
      final decoded = jsonDecode(widget.controller.text);
      return decoded is List
          ? decoded.map((value) => '$value').toList()
          : const [];
    } on FormatException {
      return widget.controller.text.isEmpty
          ? const []
          : [widget.controller.text];
    }
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.controller,
    required this.required,
    required this.validationTrigger,
  });

  final String label;
  final TextEditingController controller;
  final bool required;
  final int validationTrigger;

  @override
  Widget build(BuildContext context) => CustomTextField(
    controller: controller,
    labelText: label,
    hintText: 'Select date',
    readOnly: true,
    prefixIcon: const Icon(Icons.calendar_today_outlined),
    suffixIcon: const Icon(Icons.calendar_month_outlined),
    onTap: () async {
      final selected = await showDatePicker(
        context: context,
        firstDate: DateTime(1900),
        lastDate: DateTime(2100),
        initialDate: DateTime.tryParse(controller.text) ?? DateTime.now(),
      );
      if (selected != null) {
        controller.text = selected.toIso8601String().substring(0, 10);
      }
    },
    validator: (value) {
      if (required && (value == null || value.isEmpty)) {
        return 'This field is required.';
      }
      return value != null &&
              value.isNotEmpty &&
              DateTime.tryParse(value) == null
          ? 'Enter a valid date.'
          : null;
    },
    validationTrigger: validationTrigger,
  );
}

class _BooleanField extends StatelessWidget {
  const _BooleanField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: errorText == null ? Colors.grey.shade300 : Colors.red,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
        ),
        RadioGroup<String>(
          groupValue: value.isEmpty ? null : value,
          onChanged: (selected) {
            if (selected != null) onChanged(selected);
          },
          child: Row(
            children: [_option('true', 'Yes'), _option('false', 'No')],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: const TextStyle(color: Colors.red, fontSize: 12),
          ),
        ],
      ],
    ),
  );

  Widget _option(String optionValue, String text) => Expanded(
    child: InkWell(
      onTap: () => onChanged(optionValue),
      borderRadius: BorderRadius.circular(8),
      child: Row(
        children: [
          Radio<String>(value: optionValue, activeColor: AppTheme.primary),
          Text(text),
        ],
      ),
    ),
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/shared/widgets/forms/shake_widget.dart';

/// Dropdown option helper
class DropdownOption {
  final String value;
  final String label;

  const DropdownOption({required this.value, required this.label});
}

/// Standard dropdown menu matching app theme
class StandardDropdownMenu extends StatelessWidget {
  final String label;
  final String hintText;
  final String? initialSelection;
  final List<DropdownOption> options;
  final ValueChanged<String?> onSelected;
  final bool enabled;
  final Widget? leadingIcon;

  /// When non-null, shows a red border, shake animation, and error text below.
  final String? errorText;

  const StandardDropdownMenu({
    required this.label,
    required this.hintText,
    required this.initialSelection,
    required this.options,
    required this.onSelected,
    this.enabled = true,
    this.leadingIcon,
    this.errorText,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ShakeWidget(
      errorText: errorText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownMenu<String>(
            enabled: enabled,
            initialSelection: initialSelection,
            expandedInsets: EdgeInsets.zero,
            label: Text(label),
            hintText: hintText,
            leadingIcon: leadingIcon == null
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: IconTheme(
                          data: const IconThemeData(
                            color: Colors.black45,
                            size: 20,
                          ),
                          child: leadingIcon!,
                        ),
                      ),
                      Container(
                        height: 24,
                        width: 1,
                        color: Colors.grey.shade300,
                        margin: const EdgeInsets.only(right: 12),
                      ),
                    ],
                  ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 16,
                horizontal: 16,
              ),
              prefixIconConstraints: const BoxConstraints(),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: errorText != null ? Colors.red : Colors.grey.shade300,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: errorText != null ? Colors.red : Colors.grey.shade300,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppTheme.primary, width: 1),
              ),
            ),
            menuStyle: MenuStyle(
              backgroundColor: WidgetStateProperty.all(Colors.white),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              elevation: WidgetStateProperty.all(4),
              padding: WidgetStateProperty.all(
                const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
            menuHeight: 300,
            dropdownMenuEntries: options.map((option) {
              return DropdownMenuEntry<String>(
                value: option.value,
                label: option.label,
              );
            }).toList(),
            onSelected: onSelected,
          ),
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 16),
              child: Text(
                errorText!,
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
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/shared/widgets/forms/shake_widget.dart';
import 'standard_dropdown_menu.dart';

/// Multi-select dropdown that matches StandardDropdownMenu styling exactly.
/// Accepts the same [DropdownOption] list and returns a list of selected values.
class MultiSelectDropdownField extends StatefulWidget {
  final String label;
  final String hintText;
  final List<DropdownOption> options;
  final List<String> selectedValues;
  final ValueChanged<List<String>> onChanged;
  final bool isLoading;

  /// When non-null, shows a red border, shake animation, and error text below.
  final String? errorText;

  const MultiSelectDropdownField({
    required this.label,
    required this.hintText,
    required this.options,
    required this.selectedValues,
    required this.onChanged,
    this.isLoading = false,
    this.errorText,
    super.key,
  });

  @override
  State<MultiSelectDropdownField> createState() =>
      _MultiSelectDropdownFieldState();
}

class _MultiSelectDropdownFieldState extends State<MultiSelectDropdownField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _fade;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _isOpen = !_isOpen);
    _isOpen ? _anim.forward() : _anim.reverse();
  }

  void _close() {
    if (!_isOpen) return;
    setState(() => _isOpen = false);
    _anim.reverse();
  }

  void _toggleValue(String value) {
    final updated = List<String>.from(widget.selectedValues);
    updated.contains(value) ? updated.remove(value) : updated.add(value);
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    return ShakeWidget(
      errorText: widget.errorText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TapRegion(
            onTapOutside: (_) => _close(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_buildTrigger(), if (_isOpen) _buildDropdown()],
            ),
          ),
          if (widget.errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 16),
              child: Text(
                widget.errorText!,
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

  // ── Trigger ───────────────────────────────────────────────────────────────

  Widget _buildTrigger() {
    final hasSelection = widget.selectedValues.isNotEmpty;
    final selectedLabels = widget.options
        .where((o) => widget.selectedValues.contains(o.value))
        .map((o) => o.label)
        .join(', ');

    return GestureDetector(
      onTap: widget.isLoading ? null : _toggle,
      child: InputDecorator(
        isFocused: _isOpen,
        isEmpty: !hasSelection,
        decoration: InputDecoration(
          labelText: widget.label,
          labelStyle: TextStyle(color: Colors.grey.shade700),
          floatingLabelStyle: TextStyle(color: Colors.grey.shade700),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: widget.errorText != null
                  ? Colors.red
                  : Colors.grey.shade300,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: widget.errorText != null
                  ? Colors.red
                  : Colors.grey.shade300,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppTheme.primary, width: 1),
          ),
          prefixIcon: widget.isLoading
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primary,
                    ),
                  ),
                )
              : null,
          suffixIcon: const Icon(Icons.arrow_drop_down),
          suffixIconColor: Colors.grey,
        ),
        child: hasSelection
            ? Text(
                selectedLabels,
                style: const TextStyle(fontSize: 16),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  // ── Dropdown ──────────────────────────────────────────────────────────────

  Widget _buildDropdown() {
    return FadeTransition(
      opacity: _fade,
      child: Container(
        margin: const EdgeInsets.only(top: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        constraints: const BoxConstraints(maxHeight: 260),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: _buildDropdownContent(),
        ),
      ),
    );
  }

  Widget _buildDropdownContent() {
    if (widget.options.isEmpty) {
      return _buildMessage(
        Icons.cloud_sync_outlined,
        'No options available',
        subtitle: 'Sync your data first',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 4),
      shrinkWrap: true,
      itemCount: widget.options.length,
      separatorBuilder: (_, _) =>
          Divider(height: 1, color: Colors.grey.shade100),
      itemBuilder: (_, i) => _buildOptionTile(widget.options[i]),
    );
  }

  Widget _buildOptionTile(DropdownOption option) {
    final isSelected = widget.selectedValues.contains(option.value);
    return InkWell(
      onTap: () => _toggleValue(option.value),
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: isSelected
                  ? Icon(
                      Icons.check_box_rounded,
                      key: const ValueKey('checked'),
                      size: 22,
                      color: Colors.green.shade600,
                    )
                  : Icon(
                      Icons.check_box_outline_blank_rounded,
                      key: const ValueKey('unchecked'),
                      size: 22,
                      color: Colors.grey.shade400,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                option.label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage(IconData icon, String title, {String? subtitle}) {
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

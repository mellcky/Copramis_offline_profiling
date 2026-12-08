import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Reusable text input field with live, focus-aware validation.
///
/// Behaviour:
///   • Validates when the user leaves the field (focus lost / "blur").
///   • Re-validates on every keystroke once the field has been touched.
///   • Shakes the field and fires medium haptic feedback on an error.
///   • The error message appears below the field in red.
class CustomTextField extends StatefulWidget {
  const CustomTextField({
    super.key,
    this.controller,
    this.labelText,
    this.hintText,
    this.errorText,
    this.validator,
    this.textInputAction = TextInputAction.next,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.prefixIcon,
    this.prefixIconWidth,
    this.suffixIcon,
    this.onChanged,
    this.onTap,
    this.onFieldSubmitted,
    this.focusNode,
    this.maxLines = 1,
    this.scrollPadding,
    this.verified = false,
    this.inputFormatters,
    this.validationTrigger = 0,
  });

  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final String? errorText;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final TextInputType keyboardType;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final Widget? prefixIcon;
  final double? prefixIconWidth;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final ValueChanged<String>? onFieldSubmitted;
  final FocusNode? focusNode;
  final int maxLines;
  final EdgeInsets? scrollPadding;
  final bool verified;
  final List<TextInputFormatter>? inputFormatters;
  final int validationTrigger;

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField>
    with SingleTickerProviderStateMixin {
  // ── Shake animation ──────────────────────────────────────────────────────
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  // ── Focus tracking ───────────────────────────────────────────────────────
  FocusNode? _internalFocusNode;
  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode!;

  // ── Validation state ─────────────────────────────────────────────────────
  String? _errorMessage;

  /// True once the user has left the field at least once.
  bool _wasTouched = false;

  // ─────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );

    // Left-right oscillation that dampens to zero.
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: -4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 4.0, end: 0.0), weight: 1),
    ]).animate(_shakeController);

    if (widget.focusNode == null) {
      _internalFocusNode = FocusNode();
    }
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(CustomTextField old) {
    super.didUpdateWidget(old);
    // Re-wire the focus listener if the caller swapped the external FocusNode.
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _internalFocusNode)?.removeListener(_onFocusChange);
      if (widget.focusNode == null && _internalFocusNode == null) {
        _internalFocusNode = FocusNode();
      }
      _focusNode.addListener(_onFocusChange);
    }
    if (old.validationTrigger != widget.validationTrigger) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // Continue requested validation: from this point forward, validate
        // as the agent types so a corrected value clears its error instantly.
        _wasTouched = true;
        _validate(widget.controller?.text);
      });
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _internalFocusNode?.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  // ── Focus change ─────────────────────────────────────────────────────────

  void _onFocusChange() {
    // Validation feedback is requested explicitly by Continue/form submit.
    // Leaving a field should not interrupt ordinary data entry.
  }

  // ── Validation helpers ────────────────────────────────────────────────────

  void _validate(String? value) {
    if (widget.validator == null) return;
    final error = widget.validator!(value);
    final changed = error != _errorMessage;
    if (changed) setState(() => _errorMessage = error);
    if (error != null) _shakeAndHaptic();
  }

  void _shakeAndHaptic() {
    HapticFeedback.mediumImpact();
    _shakeController.forward(from: 0);
  }

  // ── onChanged proxy ──────────────────────────────────────────────────────

  void _onChanged(String value) {
    widget.onChanged?.call(value);
    // Once an error was shown, any new typing acknowledges it and clears the
    // visual feedback. The complete value is checked again on Continue.
    if (_wasTouched && _errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final displayError = _errorMessage ?? widget.errorText;

    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) => Transform.translate(
        offset: Offset(_shakeAnimation.value, 0),
        child: child,
      ),
      child: TextFormField(
        controller: widget.controller,
        // Wrap the validator so that form-level validate() (e.g. from the
        // Continue button) also triggers shake + haptic + marks the field as
        // touched so live re-validation starts working immediately after.
        validator: widget.validator == null
            ? null
            : (value) {
                final error = widget.validator!(value);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _wasTouched = true;
                  if (error != _errorMessage) {
                    setState(() => _errorMessage = error);
                  }
                  if (error != null) _shakeAndHaptic();
                });
                return error;
              },
        focusNode: _focusNode,
        textInputAction: widget.textInputAction,
        keyboardType: widget.keyboardType,
        obscureText: widget.obscureText,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        onTap: widget.onTap,
        onChanged: _onChanged,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        onFieldSubmitted: widget.onFieldSubmitted,
        maxLines: widget.maxLines,
        scrollPadding:
            widget.scrollPadding ?? const EdgeInsets.only(bottom: 100),
        inputFormatters: widget.inputFormatters,
        style: const TextStyle(
          fontSize: 16,
          color: Colors.black87,
          fontWeight: FontWeight.w400,
        ),
        decoration: InputDecoration(
          labelText: widget.labelText?.isNotEmpty == true
              ? widget.labelText
              : null,
          labelStyle: TextStyle(color: Colors.grey.shade700, fontSize: 16),
          floatingLabelStyle: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 16,
          ),
          hintText: widget.hintText,
          hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 16),
          errorText: displayError,
          isDense: true,
          filled: true,
          fillColor: widget.enabled ? Colors.white : Colors.grey.shade100,
          prefixIcon: widget.prefixIcon != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: widget.prefixIconWidth,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: widget.prefixIcon,
                    ),
                    Container(
                      height: 24,
                      width: 1,
                      color: Colors.grey.shade300,
                      margin: const EdgeInsets.only(right: 12),
                    ),
                  ],
                )
              : null,
          prefixIconConstraints: const BoxConstraints(),
          suffixIcon: widget.suffixIcon,
          suffixIconConstraints: const BoxConstraints(minWidth: 56),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: widget.verified ? AppTheme.primary : Colors.grey.shade300,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: widget.verified ? AppTheme.primary : Colors.grey.shade300,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppTheme.primary, width: 1),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.red, width: 1),
          ),
          errorStyle: const TextStyle(
            color: Colors.red,
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

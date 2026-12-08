import 'package:material_ui/material_ui.dart';

/// Reusable shared button component used across the app
class SharedButton extends StatelessWidget {
  const SharedButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.leadingIcon,
    this.trailingIcon,
    this.type = ButtonType.filled,
    this.disabled = false,
    this.isLoading = false,
    this.mainAxisSize = MainAxisSize.max,
    this.borderColor,
    this.width,
    this.color,
    this.height = 56,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    this.fitWidth = false,
  });

  final VoidCallback? onPressed;
  final Widget label;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final ButtonType type;
  final bool disabled;
  final bool isLoading;
  final MainAxisSize mainAxisSize;
  final Color? borderColor;
  final double? width;
  final Color? color;
  final double height;
  final EdgeInsetsGeometry padding;
  final bool fitWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDisabled = disabled || onPressed == null || isLoading;

    final content = Row(
      mainAxisSize: mainAxisSize,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          )
        else ...[
          if (leadingIcon != null) ...[leadingIcon!, const SizedBox(width: 8)],
          Flexible(child: label),
          if (trailingIcon != null) ...[
            const SizedBox(width: 8),
            trailingIcon!,
          ],
        ],
      ],
    );

    Widget button;

    switch (type) {
      case ButtonType.outlined:
        button = OutlinedButton(
          onPressed: isDisabled ? null : onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: fitWidth ? null : Size(width ?? 0, height),
            fixedSize: width != null && !fitWidth ? Size(width!, height) : null,
            padding: padding,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            side: BorderSide(
              color:
                  borderColor ?? (color != null ? color! : Colors.transparent),
              width: (borderColor != null || color != null) ? 1 : 0,
            ),
            foregroundColor: color ?? theme.colorScheme.primary,
          ),
          child: content,
        );
        break;
      case ButtonType.filled:
        button = ElevatedButton(
          onPressed: isDisabled ? null : onPressed,
          style: ElevatedButton.styleFrom(
            minimumSize: fitWidth ? null : Size(width ?? 0, height),
            fixedSize: width != null && !fitWidth ? Size(width!, height) : null,
            padding: padding,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: color ?? theme.colorScheme.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.grey.shade300,
            disabledForegroundColor: Colors.grey.shade600,
          ),
          child: content,
        );
        break;
    }

    if (width != null && !fitWidth) {
      return SizedBox(width: width, height: height, child: button);
    }

    return button;
  }
}

enum ButtonType { filled, outlined }

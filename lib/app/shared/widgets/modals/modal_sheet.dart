import 'package:material_ui/material_ui.dart';

/// Drag handle widget - displayed ABOVE the sheet (outside)
///  SheetDragHandle
class SheetDragHandle extends StatelessWidget {
  const SheetDragHandle({super.key, this.topPadding});

  final double? topPadding;

  static const double _defaultTopPadding = 19.0;
  static const double _dragHandleHeight = 3.0;
  static const double _dragHandleWidth = 50.0;
  static const double _dragHandleBottomOffset = 8.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height:
          (topPadding ?? _defaultTopPadding) +
          _dragHandleHeight +
          _dragHandleBottomOffset,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8.0),
          width: _dragHandleWidth,
          height: _dragHandleHeight,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(1.5),
          ),
        ),
      ),
    );
  }
}

/// Sheet shape - the actual content container with rounded corners
///  SheetShape
class SheetShape extends StatelessWidget {
  const SheetShape({
    super.key,
    required this.child,
    this.backgroundColor,
    this.bottomPadding,
  });

  final Widget child;
  final Color? backgroundColor;
  final double? bottomPadding;

  static const double _defaultBottomPadding = 12.0;

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    final effectiveBottomPadding = keyboardVisible
        ? 0.0
        : (bottomPadding ??
              MediaQuery.of(context).padding.bottom + _defaultBottomPadding);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: effectiveBottomPadding),
        child: child,
      ),
    );
  }
}

/// Helper to show bottom sheet
/// Drag handle is OUTSIDE the sheet (above it)
/// Sheet can be dragged down to dismiss (unless isDismissible is false)
Future<T?> showCustomBottomSheet<T>({
  required BuildContext context,
  required Widget child,
  bool isDismissible = true,
  bool isScrollControlled = true,
  bool useRootNavigator = true,
  bool showDragHandle = true,
  double? fixedHeight,
  void Function(bool, T?)? onPopInvokedWithResult,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: useRootNavigator,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: isDismissible && showDragHandle,
    backgroundColor: Colors.transparent,
    transitionAnimationController: null,
    builder: (context) {
      final sheetContent = fixedHeight != null
          ? SizedBox(
              height: fixedHeight,
              child: SheetShape(child: child),
            )
          : Flexible(child: SheetShape(child: child));

      return PopScope(
        canPop: isDismissible,
        onPopInvokedWithResult: onPopInvokedWithResult,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Only show drag handle if enabled
            if (showDragHandle)
              GestureDetector(
                onTap: isDismissible ? () => Navigator.pop(context) : null,
                behavior: HitTestBehavior.opaque,
                child: const SheetDragHandle(),
              ),
            // Actual sheet content with rounded corners
            sheetContent,
          ],
        ),
      );
    },
  );
}

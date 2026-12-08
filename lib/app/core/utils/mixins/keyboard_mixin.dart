import 'package:material_ui/material_ui.dart';

/// Mixin for handling keyboard visibility and interactions
mixin KeyboardMixin {
  /// Dismisses the keyboard by removing focus from the current focused widget
  void dismissKeyboard(BuildContext context) {
    final currentFocus = FocusScope.of(context);
    if (!currentFocus.hasPrimaryFocus && currentFocus.focusedChild != null) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  /// Force dismisses the keyboard regardless of focus state
  void forceDismissKeyboard(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    FocusScope.of(context).unfocus();
  }

  /// Dismisses keyboard and then executes a callback
  void dismissKeyboardThen(BuildContext context, VoidCallback callback) {
    forceDismissKeyboard(context);
    Future.delayed(const Duration(milliseconds: 100), callback);
  }

  /// Checks if the keyboard is currently visible
  bool isKeyboardVisible(BuildContext context) {
    return MediaQuery.of(context).viewInsets.bottom > 0;
  }
}

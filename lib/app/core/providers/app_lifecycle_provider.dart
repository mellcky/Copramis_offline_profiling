import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider to track app lifecycle state
/// Used to pause internet checking when app is in background
final appLifecycleProvider =
    NotifierProvider<AppLifecycleNotifier, AppLifecycleState>(
      AppLifecycleNotifier.new,
    );

class AppLifecycleNotifier extends Notifier<AppLifecycleState> {
  @override
  AppLifecycleState build() {
    return AppLifecycleState.resumed;
  }

  void setLifecycleState(AppLifecycleState newState) {
    state = newState;
  }
}

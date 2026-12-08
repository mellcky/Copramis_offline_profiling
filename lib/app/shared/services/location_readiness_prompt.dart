import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../widgets/modals/confirmation_dialog.dart';
import 'location_service.dart';

/// Checks location readiness for a form and explains the next action when the
/// user must enable device location or allow permission in settings.
Future<bool> promptForLocationReadiness(BuildContext context) async {
  final readiness = await LocationService.checkReadiness();
  if (!context.mounted || readiness == LocationReadiness.ready) return false;

  switch (readiness) {
    case LocationReadiness.serviceDisabled:
      return _showSettingsPrompt(
        context,
        title: 'Enable Location',
        message:
            'Turn on device location to capture location details in this form.',
        actionLabel: 'Enable Location',
        openSettings: Geolocator.openLocationSettings,
      );
    case LocationReadiness.permissionDeniedForever:
      return _showSettingsPrompt(
        context,
        title: 'Allow Location Access',
        message:
            'Location permission is blocked for this app. Enable it in App Settings.',
        actionLabel: 'Open App Settings',
        openSettings: Geolocator.openAppSettings,
      );
    case LocationReadiness.permissionDenied:
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Location permission was not granted. You can enable it later in App Settings.',
          ),
        ),
      );
      return false;
    case LocationReadiness.ready:
      return false;
  }
}

Future<bool> _showSettingsPrompt(
  BuildContext context, {
  required String title,
  required String message,
  required String actionLabel,
  required Future<bool> Function() openSettings,
}) async {
  final shouldOpen = await showConfirmationDialog(
    context: context,
    title: title,
    message: message,
    confirmLabel: actionLabel,
    cancelLabel: 'Not now',
    icon: Icons.location_on_outlined,
  );
  if (!shouldOpen) return false;
  await openSettings();
  return true;
}

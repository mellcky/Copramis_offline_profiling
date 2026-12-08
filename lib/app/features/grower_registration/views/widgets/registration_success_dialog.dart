import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/providers/data_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Success dialog shown after registration submission
class RegistrationSuccessDialog extends ConsumerWidget {
  final VoidCallback onDone;

  const RegistrationSuccessDialog({super.key, required this.onDone});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target =
        ref.watch(activeServiceProvider).value?.registrationTarget.toLowerCase()
        ?? 'profile';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 40,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Registration Successful!',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'The $target has been successfully registered. Data will be synced when online.',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onDone,
          style: TextButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Done'),
        ),
      ],
      actionsAlignment: MainAxisAlignment.center,
    );
  }
}

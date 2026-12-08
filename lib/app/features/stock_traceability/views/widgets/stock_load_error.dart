import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/buttons/shared_button.dart';

class StockLoadError extends StatelessWidget {
  const StockLoadError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.assignment_late_outlined, size: 48),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          SharedButton(
            onPressed: onRetry,
            mainAxisSize: MainAxisSize.min,
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

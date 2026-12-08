import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:copramis_tool/app/features/dashboard/providers/dashboard_providers.dart';
import 'package:copramis_tool/app/features/error_resolution/providers/error_resolution_providers.dart';
import '../widgets/sync_error_card.dart';

/// Dedicated page listing all ERROR-status grower registrations.
///
/// Tapping a card opens [GrowerFixPage] where the error detail is visible.
/// When all errors are cleared the page shows a success empty state.
class FailedGrowersPage extends ConsumerWidget {
  const FailedGrowersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final errorsAsync = ref.watch(errorRegistrationsProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundWhite,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => context.go(Routes.dashboard),
        ),
        title: errorsAsync.when(
          data: (errors) => Text(
            'Failed Growers (${errors.length})',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          loading: () => const Text(
            'Failed Growers',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          error: (_, _) => const Text(
            'Failed Growers',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ),

      body: SafeArea(
        child: errorsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text(
              'Failed to load errors: $e',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
            ),
          ),
          data: (errors) {
            if (errors.isEmpty) return const _EmptyState();

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              itemCount: errors.length,
              itemBuilder: (context, index) {
                final reg = errors[index];
                return SyncErrorCard(
                  registration: reg,
                  onFix: () {
                    // Pre-warm the fix-page data while the push animation
                    // plays so the data is ready (or nearly ready) by the
                    // time the form becomes visible.
                    ref.read(growerFixDetailsProvider(reg['id'] as int));
                    context.push(Routes.growerFix, extra: reg['id'] as int);
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Shown when there are no more failed records.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.success,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'All Errors Resolved!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No failed grower records. Registration is now unlocked.',
              style: TextStyle(fontSize: 13.5, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go(Routes.dashboard),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Back to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}

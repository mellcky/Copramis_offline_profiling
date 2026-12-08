import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';

import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:copramis_tool/app/core/services/navigation/error_lock_guard.dart';

import '../../providers/error_resolution_providers.dart';
import '../widgets/sync_error_card.dart';

/// Page shown when push sync has ERROR records that need user attention.
/// Registration is locked while this page is active.
class ErrorResolutionPage extends ConsumerWidget {
  const ErrorResolutionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final errorAsync = ref.watch(errorRegistrationsProvider);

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
        title: const Text(
          'Sync Errors',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: errorAsync.when(
          data: (errors) {
            if (errors.isEmpty) {
              // No errors — auto-navigate back to dashboard
              WidgetsBinding.instance.addPostFrameCallback((_) {
                ref.read(errorLockProvider.notifier).unlock();
                if (context.mounted) context.go(Routes.dashboard);
              });
              return const Center(child: CircularProgressIndicator());
            }
            return ListView.builder(
              itemCount: errors.length,
              itemBuilder: (context, index) {
                final reg = errors[index];
                return SyncErrorCard(
                  registration: reg,
                  onFix: () =>
                      context.push(Routes.growerFix, extra: reg['id'] as int),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text(
              'Failed to load errors: $e',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ),
        ),
      ),
    );
  }
}

// errorRegistrationsProvider is defined in error_resolution_providers.dart

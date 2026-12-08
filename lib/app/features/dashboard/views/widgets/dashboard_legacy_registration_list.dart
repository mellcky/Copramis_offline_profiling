import 'package:copramis_tool/app/core/providers/sync_providers.dart';
import 'package:copramis_tool/app/features/dashboard/providers/dashboard_providers.dart';
import 'package:copramis_tool/app/features/dashboard/views/widgets/dashboard_empty_state.dart';
import 'package:copramis_tool/app/features/dashboard/views/widgets/grower_card.dart';
import 'package:copramis_tool/app/features/dashboard/views/widgets/grower_detail_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DashboardLegacyRegistrationList extends ConsumerWidget {
  const DashboardLegacyRegistrationList({
    required this.growers,
    required this.subjectPlural,
    required this.canRegister,
    super.key,
  });

  final AsyncValue<List<GrowerSummary>> growers;
  final String? subjectPlural;
  final bool canRegister;

  @override
  Widget build(BuildContext context, WidgetRef ref) => growers.when(
    data: (items) {
      if (items.isEmpty) {
        return DashboardEmptyState(
          subjectPlural: subjectPlural,
          canRegister: canRegister,
        );
      }
      return RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(registeredGrowersProvider);
          ref.invalidate(totalGrowersCountProvider);
          ref.invalidate(syncedGrowersCountProvider);
          ref.invalidate(failedGrowersCountProvider);
          ref.invalidate(pendingCountProvider);
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          itemCount: items.length,
          itemBuilder: (_, index) => GrowerCard(
            grower: items[index],
            onTap: () => showGrowerDetailSheet(context, items[index]),
          ),
        ),
      );
    },
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (_, _) => _LoadError(
      onRetry: () => ref.invalidate(registeredGrowersProvider),
      subjectPlural: subjectPlural,
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry, required this.subjectPlural});
  final VoidCallback onRetry;
  final String? subjectPlural;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.error_outline, size: 48, color: Colors.grey.shade400),
        const SizedBox(height: 12),
        Text(
          'Failed to load ${(subjectPlural ?? 'registrations').toLowerCase()}',
          style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

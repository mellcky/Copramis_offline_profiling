import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/internet_status_stream_provider.dart';
import '../../../../core/services/navigation/app_router.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';
import '../../../../shared/widgets/app_drawer.dart';
import '../../../../shared/widgets/buttons/shared_button.dart';
import '../../../../shared/widgets/workspace_switch_sheet.dart';
import '../../models/stock_models.dart';
import '../../providers/stock_traceability_providers.dart';
import '../widgets/stock_schedule_dashboard_section.dart';
import '../widgets/stock_submission_card_host.dart';

class StockDashboardPage extends ConsumerWidget {
  const StockDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasInternet = ref.watch(hasInternetConnectionProvider);
    final countsAsync = ref.watch(stockCountsProvider);
    final recentAsync = ref.watch(stockRecentSubmissionsProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundWhite,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: AppTheme.textPrimary),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text(
          'Crop Traceability',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        actions: [
          Icon(
            hasInternet ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            color: hasInternet ? AppColors.success : AppColors.destructive,
            size: 20,
          ),
          IconButton(
            tooltip:'Switch workspace',
            icon: const Icon(Icons.swap_horiz_rounded),
            color: AppTheme.textSecondary,
            onPressed: () => showWorkspaceSwitchSheet(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => invalidateStockDashboard(ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              countsAsync.when(
                data: (counts) => _StockStatsRow(counts: counts),
                loading: () => const _StockStatsRow(counts: StockCounts()),
                error: (_, _) => const _StockStatsRow(counts: StockCounts()),
              ),
              const SizedBox(height: 22),
              _StockSyncCard(hasInternet: hasInternet),
              const SizedBox(height: 24),
              const StockScheduleDashboardSection(),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Crop Events',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  recentAsync.maybeWhen(
                    data: (items) => Text(
                      '${items.length} shown',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              recentAsync.when(
                data: (items) {
                  if (items.isEmpty) return const _StockEmptyState();
                  return Column(
                    children: items
                        .map((item) => StockSubmissionCardHost(item: item))
                        .toList(),
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => _MessageState(
                  icon: Icons.error_outline,
                  title: 'Could not load stock events',
                  message: error.toString(),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text(
          'Start Crop Tracing',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        onPressed: () => context.push(Routes.stockTracing),
      ),
    );
  }
}

class _StockStatsRow extends StatelessWidget {
  const _StockStatsRow({required this.counts});

  final StockCounts counts;

  @override
  Widget build(BuildContext context) {
    const divider = SizedBox(
      height: 42,
      child: VerticalDivider(width: 1, thickness: 1, color: Color(0xFFDDDDDD)),
    );
    return Row(
      children: [
        Expanded(
          child: _StatItem(
            value: '${counts.pending}',
            label: 'Pending',
            color: AppColors.primary,
          ),
        ),
        divider,
        Expanded(
          child: _StatItem(
            value: '${counts.synced}',
            label: 'Synced',
            color: AppColors.success,
          ),
        ),
        divider,
        Expanded(
          child: _StatItem(
            value: '${counts.failed}',
            label: 'Failed',
            color: AppColors.destructive,
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}

class _StockSyncCard extends ConsumerWidget {
  const _StockSyncCard({required this.hasInternet});

  final bool hasInternet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(stockSyncUiProvider);
    final counts = ref
        .watch(stockCountsProvider)
        .maybeWhen(data: (value) => value, orElse: () => null);
    final canPull = hasInternet && !syncState.isSyncing;
    final canPush =
        hasInternet && !syncState.isSyncing && (counts?.pending ?? 0) > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasInternet
            ? AppColors.primary.withValues(alpha: 0.07)
            : AppColors.destructive.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasInternet
              ? AppColors.primary.withValues(alpha: 0.1)
              : AppColors.destructive.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                hasInternet ? Icons.cloud_done : Icons.cloud_off,
                color: hasInternet ? AppColors.primary : AppColors.destructive,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      syncState.isSyncing
                          ? syncState.message ?? 'Syncing...'
                          : hasInternet
                          ? 'Online - crop sync ready'
                          : 'Offline mode',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasInternet
                          ? '${counts?.pending ?? 0} stock event(s) pending'
                          : 'New stock events will be saved locally.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (syncState.isSyncing) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(minHeight: 3),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SharedButton(
                  height: 44,
                  color: Colors.white,
                  disabled: !canPull,
                  onPressed: canPull ? () => _pull(context, ref) : null,
                  leadingIcon: Icon(
                    Icons.cloud_download_outlined,
                    color: canPull ? AppColors.primary : Colors.grey.shade400,
                    size: 18,
                  ),
                  label: Text(
                    'Pull Data',
                    style: TextStyle(
                      color: canPull ? AppColors.primary : Colors.grey.shade400,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SharedButton(
                  height: 44,
                  color: Colors.white,
                  disabled: !canPush,
                  onPressed: canPush ? () => _push(context, ref) : null,
                  leadingIcon: Icon(
                    Icons.cloud_upload_outlined,
                    color: canPush ? AppTheme.secondary : Colors.grey.shade400,
                    size: 18,
                  ),
                  label: Text(
                    'Push Data',
                    style: TextStyle(
                      color: canPush
                          ? AppTheme.secondary
                          : Colors.grey.shade400,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pull(BuildContext context, WidgetRef ref) async {
    debugPrint('[StockDashboard] Pull Data button tapped');
    final notifier = ref.read(stockSyncUiProvider.notifier);
    notifier.start('Pulling stock config...');
    final result = await ref.read(stockSyncManagerProvider).pullConfig();
    debugPrint(
      '[StockDashboard] Pull finished success=${result.success} message=${result.message} error=${result.error}',
    );
    notifier.finish(message: result.message, error: result.error);
    invalidateStockDashboard(ref);
    if (!context.mounted) return;
    _showResult(context, result.success, result.message ?? result.error);
  }

  Future<void> _push(BuildContext context, WidgetRef ref) async {
    debugPrint('[StockDashboard] Push Data button tapped');
    final notifier = ref.read(stockSyncUiProvider.notifier);
    notifier.start('Pushing stock events...');
    final result = await ref.read(stockSyncManagerProvider).pushPending();
    debugPrint(
      '[StockDashboard] Push finished success=${result.success} message=${result.message} error=${result.error}',
    );
    notifier.finish(message: result.message, error: result.error);
    invalidateStockDashboard(ref);
    if (!context.mounted) return;
    _showResult(context, result.success, result.message ?? result.error);
  }

  void _showResult(BuildContext context, bool success, String? message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message ?? (success ? 'Done' : 'Sync failed')),
        backgroundColor: success ? AppColors.success : AppColors.destructive,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _StockEmptyState extends StatelessWidget {
  const _StockEmptyState();

  @override
  Widget build(BuildContext context) {
    return const _MessageState(
      icon: Icons.route_outlined,
      title: 'No stock events yet',
      message: 'Tap Start Crop Tracing when you are ready to record events.',
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 44),
      child: Column(
        children: [
          Icon(icon, size: 52, color: Colors.grey.shade300),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

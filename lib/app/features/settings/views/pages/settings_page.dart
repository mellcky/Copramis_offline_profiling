import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_mode_provider.dart';
import '../../../../core/providers/sync_providers.dart';
import '../../../../core/services/database/database_constants.dart';
import '../../../../core/services/database/database_service.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';
import '../../../../shared/widgets/modals/confirmation_dialog.dart';
import '../../../stock_traceability/providers/stock_traceability_providers.dart';
import '../../../certification_offline_v2/providers/certification_v2_state.dart';
import '../../../certification_offline_v2/providers/certification_v2_upload_providers.dart';
import '../../../certification_offline_v2/repositories/certification_v2_local_repository.dart';

final stockDataManagementStatsProvider = FutureProvider<StorageStats>((
  ref,
) async {
  final db = DatabaseService();
  final size = await db.getDatabaseSize();
  final counts = await ref.read(localStockTraceabilityRepoProvider).getCounts();
  return StorageStats(
    dbSizeBytes: size,
    recordCounts: {
      SyncStatus.pending: counts.pending,
      SyncStatus.synced: counts.synced,
      SyncStatus.error: counts.failed,
    },
  );
});

/// Includes legacy registration records and Offline v2 certification drafts.
/// READY_TO_SYNC and RETRY are the actionable pending-sync applications.
final certificationDataManagementStatsProvider = FutureProvider<StorageStats>((
  ref,
) async {
  final database = DatabaseService();
  final legacyCounts = await database.getRecordCounts();
  final v2Counts = await CertificationV2LocalRepository().draftStatusCounts();
  int add(String key, int value) => (legacyCounts[key] ?? 0) + value;
  return StorageStats(
    dbSizeBytes: await database.getDatabaseSize(),
    recordCounts: {
      ...legacyCounts,
      SyncStatus.pending: add(
        SyncStatus.pending,
        (v2Counts['READY_TO_SYNC'] ?? 0) +
            (v2Counts['RETRY'] ?? 0) +
            (v2Counts['PENDING'] ?? 0) +
            (v2Counts['CLASSIFIED'] ?? 0),
      ),
      SyncStatus.synced: add(
        SyncStatus.synced,
        (v2Counts['APPLIED'] ?? 0) + (v2Counts['NEEDS_REVIEW'] ?? 0),
      ),
      SyncStatus.error: add(
        SyncStatus.error,
        (v2Counts['REJECTED'] ?? 0) + (v2Counts['FAILED'] ?? 0),
      ),
      'DRAFT': add('DRAFT', v2Counts['DRAFT'] ?? 0),
    },
  );
});

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  @override
  void initState() {
    super.initState();
    certificationDraftStatusChanged.addListener(_refreshCertificationStats);
  }

  @override
  void dispose() {
    certificationDraftStatusChanged.removeListener(_refreshCertificationStats);
    super.dispose();
  }

  void _refreshCertificationStats() {
    ref.invalidate(certificationDataManagementStatsProvider);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final modeAsync = ref.watch(appModeProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundWhite,
        elevation: 0,
        title: const Text(
          'Data Management',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: modeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (mode) {
          final statsAsync = mode == AppMode.stockTraceability
              ? ref.watch(stockDataManagementStatsProvider)
              : ref.watch(certificationDataManagementStatsProvider);
          return statsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (stats) => _buildContent(context, ref, mode, stats),
          );
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AppMode mode,
    StorageStats stats,
  ) {
    final isStock = mode == AppMode.stockTraceability;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStorageCard(stats, isStock: isStock),
          const SizedBox(height: 20),
          _buildRecordsCard(stats),
          const SizedBox(height: 20),
          _buildActionsCard(context, ref, mode, stats),
        ],
      ),
    );
  }

  Widget _buildStorageCard(StorageStats stats, {required bool isStock}) {
    return _Card(
      title: 'Storage',
      icon: Icons.storage,
      child: Row(
        children: [
          Expanded(
            child: _StatItem(
              label: 'Database Size',
              value: stats.dbSizeMb,
              icon: Icons.save,
            ),
          ),
          Expanded(
            child: _StatItem(
              label: isStock ? 'Stock Events' : 'Total Records',
              value: stats.totalCount.toString(),
              icon: Icons.folder,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordsCard(StorageStats stats) {
    return _Card(
      title: 'Records by Status',
      icon: Icons.list_alt,
      child: Column(
        children: [
          _StatusRow(
            label: 'Pending Sync',
            count: stats.pendingCount,
            color: AppColors.warning,
          ),
          _StatusRow(
            label: 'Synced',
            count: stats.syncedCount,
            color: AppColors.success,
          ),
          _StatusRow(
            label: 'Errors',
            count: stats.errorCount,
            color: AppColors.destructive,
          ),
        ],
      ),
    );
  }

  Widget _buildActionsCard(
    BuildContext context,
    WidgetRef ref,
    AppMode mode,
    StorageStats stats,
  ) {
    final isStock = mode == AppMode.stockTraceability;
    return _Card(
      title: 'Actions',
      icon: Icons.build,
      child: Column(
        children: [
          _ActionButton(
            label: 'Clear Synced Data',
            description: isStock
                ? 'Remove ${stats.syncedCount} synced stock events'
                : 'Remove ${stats.syncedCount} synced registrations',
            icon: Icons.delete_sweep,
            enabled: stats.syncedCount > 0,
            onTap: () => _confirmClearSynced(context, ref, mode),
          ),
        ],
      ),
    );
  }

  void _confirmClearSynced(BuildContext context, WidgetRef ref, AppMode mode) {
    final isStock = mode == AppMode.stockTraceability;
    _showConfirmDialog(
      context,
      'Clear Synced Data',
      isStock
          ? 'This will remove all synced stock events. Pending and error events will not be affected.'
          : 'This will remove all synced registrations. Pending data will not be affected.',
      () async {
        if (isStock) {
          await ref
              .read(localStockTraceabilityRepoProvider)
              .purgeSyncedSubmissions();
          ref.invalidate(stockDataManagementStatsProvider);
          invalidateStockDashboard(ref);
        } else {
          await Future.wait([
            DatabaseService().purgeSyncedRecords(),
            CertificationV2LocalRepository().purgeSyncedDrafts(),
          ]);
          ref.invalidate(certificationDataManagementStatsProvider);
          ref.invalidate(certificationV2DashboardCountsProvider);
          notifyCertificationDraftStatusChanged();
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isStock ? 'Synced stock events cleared' : 'Synced data cleared',
              ),
            ),
          );
        }
      },
    );
  }

  Future<void> _showConfirmDialog(
    BuildContext context,
    String title,
    String message,
    Future<void> Function() onConfirm,
  ) async {
    final confirmed = await showConfirmationDialog(
      context: context,
      title: title,
      message: message,
      confirmLabel: 'Clear data',
      icon: Icons.delete_sweep_outlined,
      destructive: true,
    );
    if (!confirmed) return;
    await onConfirm();
  }
}

class _Card extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _Card({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 32, color: AppColors.primary.withValues(alpha: 0.7)),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatusRow({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          Text(
            count.toString(),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final String description;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.description,
    required this.icon,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(
            color: enabled ? Colors.grey.shade300 : Colors.grey.shade200,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: enabled ? AppTheme.textSecondary : Colors.grey.shade400,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: enabled
                          ? AppTheme.textPrimary
                          : Colors.grey.shade400,
                    ),
                  ),
                  Text(
                    description,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: enabled ? Colors.grey : Colors.grey.shade300,
            ),
          ],
        ),
      ),
    );
  }
}

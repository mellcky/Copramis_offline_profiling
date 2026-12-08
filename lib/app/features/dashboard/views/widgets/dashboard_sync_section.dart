import 'dart:async';
import 'dart:ui';
import 'package:copramis_tool/app/core/config/environment_config.dart';
import 'package:copramis_tool/app/core/services/storage/secure_storage_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copramis_tool/app/core/services/sync/push_sync_manager.dart'
    as push;
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/providers/sync_providers.dart';
import 'package:copramis_tool/app/core/providers/data_providers.dart'
    as core_data;
import 'package:copramis_tool/app/features/dashboard/providers/dashboard_providers.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/providers/certification_v2_upload_providers.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_upload_queue.dart';
import 'package:copramis_tool/app/features/grower_registration/providers/registration_data_providers.dart';
import 'package:copramis_tool/app/core/services/navigation/error_lock_guard.dart';
import 'package:copramis_tool/app/features/error_resolution/providers/error_resolution_providers.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:copramis_tool/app/shared/widgets/modals/failed_sync_bottom_sheet.dart';
import 'package:copramis_tool/app/shared/widgets/modals/success_sync_bottom_sheet.dart';
import 'package:copramis_tool/app/shared/widgets/modals/access_denied_bottom_sheet.dart';
import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:go_router/go_router.dart';

/// Dashboard Sync Section - Connected to sync functionality
class DashboardSyncSection extends ConsumerStatefulWidget {
  final bool hasInternet;
  final String? operationId;
  final Future<void> Function()? onPullCertificationData;

  const DashboardSyncSection({
    super.key,
    required this.hasInternet,
    this.operationId,
    this.onPullCertificationData,
  });

  @override
  ConsumerState<DashboardSyncSection> createState() =>
      _DashboardSyncSectionState();
}

class _DashboardSyncSectionState extends ConsumerState<DashboardSyncSection>
    with WidgetsBindingObserver {
  Timer? _processingTimer;
  bool _checkingProcessing = false;
  bool _pullingCertificationData = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _processingTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _pollProcessingBatches(),
    );
    _pollProcessingBatches();
  }

  @override
  void didUpdateWidget(covariant DashboardSyncSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.hasInternet && widget.hasInternet) {
      _pollProcessingBatches();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _pollProcessingBatches();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _processingTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollProcessingBatches() async {
    if (!widget.hasInternet || _checkingProcessing) return;
    _checkingProcessing = true;
    try {
      await CertificationV2UploadQueue().pollProcessingBatches();
      ref.invalidate(
        certificationV2ReadyDraftCountProvider(widget.operationId),
      );
    } finally {
      _checkingProcessing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasInternet = widget.hasInternet;
    final syncState = ref.watch(syncStateProvider);
    final pendingAsync = ref.watch(pendingCountProvider);
    final v2ReadyAsync = ref.watch(
      certificationV2ReadyDraftCountProvider(widget.operationId),
    );
    final pendingCount = EnvironmentConfig.isPortalRealm
        ? v2ReadyAsync.value ?? 0
        : (pendingAsync.value ?? 0) + (v2ReadyAsync.value ?? 0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: hasInternet
            ? LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.15),
                  AppColors.primary.withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : LinearGradient(
                colors: [
                  AppColors.destructive.withValues(alpha: 0.08),
                  AppColors.destructive.withValues(alpha: 0.03),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasInternet
              ? AppColors.primary.withValues(alpha: 0.03)
              : AppColors.destructive.withValues(alpha: 0.03),
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          _buildStatusRow(hasInternet, syncState, pendingCount),
          if (syncState.isSyncing) ...[
            const SizedBox(height: 12),
            _buildProgressIndicator(syncState),
          ],
          const SizedBox(height: 12),
          _buildButtonRow(context, ref, hasInternet, syncState, pendingCount),
        ],
      ),
    );
  }

  Widget _buildStatusRow(
    bool hasInternet,
    SyncState syncState,
    int pendingCount,
  ) {
    final statusText = syncState.isSyncing
        ? syncState.message ?? 'Syncing...'
        : hasInternet
        ? 'Online - Ready to Sync'
        : 'Offline Mode';
    final subtitleText = hasInternet
        ? '$pendingCount records pending sync'
        : 'Data saved locally. Sync when online.';

    return Row(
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
                statusText,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  // color: hasInternet
                  //     ? AppColors.success
                  //     : AppColors.destructive,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitleText,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressIndicator(SyncState syncState) {
    return Column(
      children: [
        LinearProgressIndicator(
          value: syncState.progress / 100,
          backgroundColor: Colors.grey.shade200,
          valueColor: AlwaysStoppedAnimation(AppColors.primary),
        ),
        const SizedBox(height: 4),
        Text(
          '${syncState.progress}%',
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildButtonRow(
    BuildContext context,
    WidgetRef ref,
    bool hasInternet,
    SyncState syncState,
    int pendingCount,
  ) {
    final canPull =
        hasInternet && !syncState.isSyncing && !_pullingCertificationData;
    final canPush = hasInternet && !syncState.isSyncing && pendingCount > 0;

    return Row(
      children: [
        Expanded(
          child: SharedButton(
            onPressed: canPull ? () => _handlePullData(context, ref) : null,
            disabled: !canPull,
            color: Colors.white,
            height: 44,
            leadingIcon: _pullingCertificationData
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.cloud_download,
                    color: canPull ? AppTheme.primary : Colors.grey.shade400,
                    size: 18,
                  ),
            label: Text(
              _pullingCertificationData ? 'Pulling…' : 'Pull Data',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: canPull ? AppTheme.primary : Colors.grey.shade400,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SharedButton(
            onPressed: canPush ? () => _handlePushData(context, ref) : null,
            disabled: !canPush,
            color: Colors.white,
            height: 44,
            leadingIcon: Icon(
              Icons.cloud_upload,
              color: canPush ? AppTheme.secondary : Colors.grey.shade400,
              size: 18,
            ),
            label: Text(
              'Push Data',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: canPush ? AppTheme.secondary : Colors.grey.shade400,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handlePullData(BuildContext context, WidgetRef ref) async {
    if (EnvironmentConfig.isPortalRealm &&
        widget.onPullCertificationData != null) {
      setState(() => _pullingCertificationData = true);
      try {
        await widget.onPullCertificationData!();
      } finally {
        if (mounted) setState(() => _pullingCertificationData = false);
      }
      return;
    }
    final syncManager = ref.read(syncManagerProvider);
    final notifier = ref.read(syncStateProvider.notifier);

    notifier.startSync('Starting sync...');

    syncManager.progressStream.listen((progress) {
      notifier.updateProgress(progress.message, progress.percent);
    });

    final result = await syncManager.pullData();
    notifier.endSync(message: result.message, error: result.error);
    ref.invalidate(pendingCountProvider);
    ref.invalidate(registeredGrowersProvider);
    ref.invalidate(totalGrowersCountProvider);
    ref.invalidate(syncedGrowersCountProvider);

    // Invalidate registration form data so freshly-synced data is visible
    // without requiring a hot restart
    ref.invalidate(wardsProvider);
    ref.invalidate(villagesByWardProvider); // â† was missing: villages by ward
    ref.invalidate(
      locationByIdProvider,
    ); // â† was missing: cached location lookups
    ref.invalidate(serviceFieldsProvider);
    ref.invalidate(requiredDocumentsProvider);
    ref.invalidate(core_data.wardsProvider);
    ref.invalidate(core_data.villagesByWardProvider); // â† was missing (core)
    ref.invalidate(core_data.serviceFieldsProvider);
    ref.invalidate(core_data.activeServiceProvider);
    ref.invalidate(core_data.requiredDocumentsProvider);
    ref.invalidate(core_data.allVillagesProvider);
    ref.invalidate(core_data.allRequiredDocumentsProvider);
    ref.invalidate(core_data.cropsProvider); // â† was missing: crops list

    if (context.mounted) {
      if (result.isEligibilityDenied) {
        await showAccessDeniedBottomSheet(
          context,
          message:
              result.error ??
              'You are not eligible to sync Grower / Premise data.',
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.success
                ? result.message ?? 'Sync complete'
                : result.error ?? 'Sync failed',
          ),
          backgroundColor: result.success
              ? AppColors.success
              : AppColors.destructive,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _handlePushData(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(syncStateProvider.notifier);
    final pushNotifier = ref.read(pushSyncStateProvider.notifier);

    notifier.startSync('Preparing upload...');
    pushNotifier.startSync('Preparing upload...');

    if (context.mounted) {
      showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'push-overlay',
        barrierColor: Colors.transparent,
        transitionDuration: Duration.zero,
        pageBuilder: (ctx, a1, a2) => const _PushProgressOverlay(),
      );
      // Yield one frame so the overlay paints before any async work starts.
      await Future.delayed(Duration.zero);
    }

    notifier.startSync('Uploading registrations...');

    try {
      String? agentId;
      final readyV2 = await ref.read(
        certificationV2ReadyDraftCountProvider(widget.operationId).future,
      );
      CertificationV2QueueResult? v2Result;
      if (readyV2 > 0) {
        final operationId = widget.operationId;
        if (operationId == null || operationId.isEmpty) {
          throw Exception('Select an operation before pushing data');
        }
        notifier.updateProgress('Uploading ready offline registrations...', 20);
        v2Result = await CertificationV2UploadQueue().pushReadyDrafts(
          operationId: operationId,
        );
        ref.invalidate(certificationV2ReadyDraftCountProvider(operationId));
      }
      if (EnvironmentConfig.isPortalRealm) {
        final message = v2Result == null
            ? 'Nothing ready to push for this operation.'
            : v2Result.blocked > 0
            ? v2Result.message ??
                  '${v2Result.blocked} registration(s) were kept locally.'
            : v2Result.failed == 0
            ? '${v2Result.submitted} registration(s) submitted for processing.'
            : '${v2Result.submitted} submitted; ${v2Result.failed} kept for retry.';
        notifier.endSync(message: message);
        pushNotifier.endSync(message: message);
        return;
      }
      final legacyReady = await ref.read(pendingCountProvider.future);
      if (legacyReady == 0) {
        final message = v2Result == null
            ? 'Nothing to sync.'
            : v2Result.blocked > 0
            ? v2Result.message ??
                  '${v2Result.blocked} registration(s) were kept locally.'
            : v2Result.failed == 0
            ? '${v2Result.submitted} registration(s) submitted for processing.'
            : '${v2Result.submitted} submitted; ${v2Result.failed} kept for retry.';
        notifier.endSync(message: message);
        pushNotifier.endSync(message: message);
        return;
      }
      if (EnvironmentConfig.isPortalRealm) {
        final userId = await SecureStorageService().getUserId();
        if (userId == null || userId.isEmpty) {
          throw Exception('Could not identify the logged-in portal user');
        }
        final agent = await ref.read(syncRepoProvider).getAgentInfo(userId);
        if (!agent.eligibleForSync) {
          throw Exception(agent.message ?? 'Agent is not eligible for sync');
        }
        agentId = agent.agentId;
      }

      final result = await executePushSync(ref, agentId: agentId);

      // Sync state already updated by executePushSync â€” just sync the old notifier
      notifier.endSync(
        message: result.success
            ? (result.failedCount == 0
                  ? 'Upload complete! ${result.successCount} records synced.'
                  : 'Upload done: ${result.successCount} synced, ${result.failedCount} failed.')
            : null,
        error: result.success ? null : result.error,
      );

      ref.invalidate(pendingCountProvider);
      ref.invalidate(registeredGrowersProvider);
      ref.invalidate(totalGrowersCountProvider);
      ref.invalidate(syncedGrowersCountProvider);
      ref.invalidate(
        errorRegistrationsProvider,
      ); // refresh Failed card in real-time

      // Re-evaluate lock state â€” if no more errors, unlock automatically.
      await ref.read(errorLockProvider.notifier).refresh();
      final lockState = ref.read(errorLockProvider).value;
      final hasRemainingErrors = lockState?.isLocked ?? false;

      if (!context.mounted) return;

      // â”€â”€ Decide which sheet to show based purely on THIS session's result â”€â”€
      //
      // result.failedCount / result.successCount come from the session-status
      // API for this specific push, so they are always accurate for what just
      // happened â€” even when there are pre-existing ERROR growers that were
      // not part of this push.

      if (result.serverUnavailable) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    result.userFriendlyError ??
                        'Unable to connect to server. Please try again.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.destructive,
            duration: const Duration(seconds: 6),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        return;
      }

      if (result.failedCount > 0) {
        // One or more records failed in THIS session â€” show failed/partial sheet.
        // Use session error messages (from session-status API) so the user
        // sees errors specific to what they just pushed, not old history.
        notifier.endSync(
          error:
              '${lockState?.errorCount ?? result.failedCount} record(s) need correction',
        );
        final sessionErrors = result.failedRecords
            .map((f) => f.errorMessage ?? '')
            .where((m) => m.isNotEmpty)
            .toList();
        showFailedSyncBottomSheetFromMessages(
          context,
          failedCount: lockState?.errorCount ?? result.failedCount,
          successCount: result.successCount, // >0 triggers partial-success UI
          rawMessages: sessionErrors.isNotEmpty
              ? sessionErrors
              : (lockState?.errorMessages ?? []),
          onFixPressed: () => context.push(Routes.failedGrowers),
        );
        return;
      }

      if (result.successCount > 0) {
        // This session was fully successful.
        // If pre-existing errors remain (growers not part of this push),
        // surface them AFTER the user dismisses the success sheet.
        showSuccessSyncBottomSheet(
          context,
          successCount: result.successCount,
          serverMessage: result.serverMessage,
          remainingErrorCount: hasRemainingErrors
              ? (lockState?.errorCount ?? 0)
              : 0,
          onDone: hasRemainingErrors
              ? () => context.push(Routes.failedGrowers)
              : null,
        );
        return;
      }

      // Edge case: 0 processed (nothing was pending)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Nothing to sync.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } catch (e) {
      notifier.endSync(error: e.toString());
      if (context.mounted) {
        final errorMessage = (e is Exception)
            ? e.toString().replaceFirst('Exception: ', '')
            : 'An unexpected error occurred. Please try again.';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    errorMessage,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.destructive,
            duration: const Duration(seconds: 6),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Full-screen blur overlay shown during push sync
// ---------------------------------------------------------------------------

class _PushProgressOverlay extends ConsumerStatefulWidget {
  const _PushProgressOverlay();

  @override
  ConsumerState<_PushProgressOverlay> createState() =>
      _PushProgressOverlayState();
}

class _PushProgressOverlayState extends ConsumerState<_PushProgressOverlay> {
  @override
  Widget build(BuildContext context) {
    // Auto-dismiss when sync finishes (completed, failed, partialSuccess).
    ref.listen<PushSyncUIState>(pushSyncStateProvider, (prev, next) {
      if (!next.isSyncing &&
          next.syncState != push.PushSyncState.idle &&
          mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    });

    final state = ref.watch(pushSyncStateProvider);
    final syncState = state.syncState;
    final isPolling = syncState == push.PushSyncState.polling;
    final isPreparing = syncState == push.PushSyncState.preparing;
    final countdown = state.countdownSeconds;
    final serverMessage = state.message;

    // â”€â”€ Determine heading + subtext based on current phase â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    const totalWait = 15;
    const cycleSubtexts = [
      null, // slot 0 â†’ replaced by serverMessage
      'Processing your records on the server\u2026',
      'Making sure everything is in order\u2026',
      'Almost done, hang tight\u2026',
    ];
    final msgIndex = (isPolling && countdown > 0)
        ? ((totalWait - countdown) ~/ 4).clamp(0, cycleSubtexts.length - 1)
        : 0;

    final String heading;
    final String subtext;

    if (isPreparing) {
      heading = 'Processing\u2026';
      subtext = 'Please wait a moment.';
    } else if (!isPolling) {
      heading = 'Uploading Records';
      subtext = 'Sending your data to the server\u2026';
    } else if (countdown > 0) {
      heading = 'Upload Received!';
      subtext = msgIndex == 0
          ? (serverMessage ?? 'Your upload was received. Processing now\u2026')
          : cycleSubtexts[msgIndex]!;
    } else {
      heading = 'Almost There\u2026';
      subtext = 'Checking in with the server for your results.';
    }

    return PopScope(
      canPop: false,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: ColoredBox(
          color: Colors.black.withValues(alpha: 0.50),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 300),
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 32,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 32,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated spinner inside a coloured circle
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppTheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      heading,
                      style: const TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.none,
                        letterSpacing: -0.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtext,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13.5,
                        height: 1.55,
                        decoration: TextDecoration.none,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (isPolling && countdown > 0) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Checking results in ${countdown}s',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 12,
                          decoration: TextDecoration.none,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

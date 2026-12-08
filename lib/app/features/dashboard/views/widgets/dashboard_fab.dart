import 'package:copramis_tool/app/core/config/environment_config.dart';
import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/offline_operation.dart';
import 'package:copramis_tool/app/shared/widgets/modals/failed_sync_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class DashboardFab extends StatelessWidget {
  const DashboardFab({
    required this.operation,
    required this.certificationReady,
    required this.openingRegistration,
    required this.isLocked,
    required this.errorCount,
    required this.errorMessages,
    required this.hasService,
    required this.registrationLabel,
    required this.onShowOperationSync,
    required this.onOpenRegistration,
    super.key,
  });

  final OfflineOperation? operation;
  final bool certificationReady;
  final bool openingRegistration;
  final bool isLocked;
  final int errorCount;
  final List<String> errorMessages;
  final bool hasService;
  final String registrationLabel;
  final VoidCallback onShowOperationSync;
  final ValueChanged<OfflineOperation> onOpenRegistration;

  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
    onPressed: EnvironmentConfig.isPortalRealm
        ? certificationReady
              ? openingRegistration
                    ? null
                    : () => onOpenRegistration(operation!)
              : onShowOperationSync
        : isLocked
        ? () => showFailedSyncBottomSheetFromMessages(
            context,
            failedCount: errorCount,
            rawMessages: errorMessages,
            onFixPressed: () => context.push(Routes.failedGrowers),
          )
        : hasService
        ? () => context.push(Routes.growerRegistration)
        : null,
    backgroundColor:
        EnvironmentConfig.isPortalRealm || (!isLocked && hasService)
        ? AppTheme.primary
        : Colors.grey.shade400,
    icon: openingRegistration && EnvironmentConfig.isPortalRealm
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2,
            ),
          )
        : Icon(_icon, color: Colors.white),
    label: Text(
      _label,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
    ),
  );

  IconData get _icon => EnvironmentConfig.isPortalRealm
      ? certificationReady
            ? Icons.person_add_alt_1_outlined
            : Icons.sync_rounded
      : isLocked
      ? Icons.lock_outline_rounded
      : hasService
      ? Icons.person_add
      : Icons.sync_problem_rounded;

  String get _label => EnvironmentConfig.isPortalRealm
      ? openingRegistration
            ? 'Opening…'
            : certificationReady
            ? operation?.registrationType ==
                      OfflineRegistrationType.warehouseOwner
                  ? 'Register Warehouse Owner'
                  : 'Register Producer'
            : 'Sync operation'
      : isLocked
      ? 'Registration Locked'
      : registrationLabel;
}

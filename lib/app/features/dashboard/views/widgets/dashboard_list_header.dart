import 'package:copramis_tool/app/core/config/environment_config.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/offline_operation.dart';
import 'package:material_ui/material_ui.dart';

class DashboardListHeader extends StatelessWidget {
  const DashboardListHeader({
    required this.operation,
    required this.loadingDrafts,
    required this.draftCount,
    required this.hasService,
    required this.subjectPlural,
    required this.legacyCount,
    super.key,
  });

  final OfflineOperation? operation;
  final bool loadingDrafts;
  final int draftCount;
  final bool hasService;
  final String? subjectPlural;
  final int? legacyCount;

  @override
  Widget build(BuildContext context) {
    if (EnvironmentConfig.isPortalRealm) {
      final isWarehouse =
          operation?.registrationType == OfflineRegistrationType.warehouseOwner;
      return _Header(
        title: isWarehouse
            ? 'Registered Warehouse Owners'
            : 'Registered Producers',
        total: loadingDrafts ? null : '$draftCount total',
      );
    }
    if (!hasService) return const SizedBox.shrink();
    return _Header(
      title: 'Registered $subjectPlural',
      total: legacyCount == null ? null : '$legacyCount total',
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.total});

  final String title;
  final String? total;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        if (total != null) Text(total!, style: const TextStyle(fontSize: 14)),
      ],
    ),
  );
}

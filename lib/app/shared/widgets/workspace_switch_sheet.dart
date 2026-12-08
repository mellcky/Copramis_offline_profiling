import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/environment_config.dart';
import '../../core/providers/app_mode_provider.dart';
import '../../core/services/navigation/app_router.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_theme.dart';
import 'modals/modal_sheet.dart';

Future<void> showWorkspaceSwitchSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final currentMode = ref
      .read(appModeProvider)
      .maybeWhen(data: (mode) => mode, orElse: () => AppMode.growerPremise);

  await showCustomBottomSheet<void>(
    context: context,
    child: WorkspaceSwitchSheet(currentMode: currentMode),
  );
}

class WorkspaceSwitchSheet extends ConsumerWidget {
  const WorkspaceSwitchSheet({super.key, required this.currentMode});
    // parameter to receive the current app mode
  final AppMode currentMode;
  static const String switchName = 'Switch Workspace';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            switchName,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose the workflow you want to continue with.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 18),
          _WorkspaceOption(
            title: 'Grower / Premise',
            subtitle: 'Register growers, premises, farms, and documents',
            icon: Icons.person_add_alt_1_outlined,
            selected: currentMode == AppMode.growerPremise,
            onTap: () => _selectMode(context, ref, AppMode.growerPremise),
          ),
          if (!EnvironmentConfig.isPortalRealm) ...[
            const SizedBox(height: 10),
            _WorkspaceOption(
              title: 'Crop Traceability',
              subtitle: 'Record crop events and trace stock activities',
              icon: Icons.route_outlined,
              selected: currentMode == AppMode.stockTraceability,
              onTap: () => _selectMode(context, ref, AppMode.stockTraceability),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _selectMode(
    BuildContext context,
    WidgetRef ref,
    AppMode mode,
  ) async {
    final selectedMode = EnvironmentConfig.isPortalRealm
        ? AppMode.growerPremise
        : mode;
    await ref.read(appModeProvider.notifier).setMode(selectedMode);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    context.go(
      selectedMode == AppMode.stockTraceability
          ? Routes.stockDashboard
          : Routes.dashboard,
    );
  }
}

class _WorkspaceOption extends StatelessWidget {
  const _WorkspaceOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppTheme.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}



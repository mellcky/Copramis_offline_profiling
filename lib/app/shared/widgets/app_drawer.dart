import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/themes/app_theme.dart';
import '../../core/themes/app_colors.dart';
import '../../core/config/environment_config.dart';
import '../../core/services/navigation/app_router.dart';
import '../../core/providers/app_info_provider.dart';
import '../../core/providers/internet_status_stream_provider.dart';
import '../../core/providers/sync_providers.dart';
import '../../features/auth/providers/auth_provider.dart';
import 'modals/confirmation_dialog.dart';
import 'modals/modal_sheet.dart';
import '../../features/dashboard/views/widgets/logout_confirmation_sheet.dart';
import '../../features/certification_offline_v2/views/widgets/certification_operation_sync_sheet.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasInternet = ref.watch(hasInternetConnectionProvider);
    final agentNameAsync = ref.watch(agentNameProvider);
    final agentName = agentNameAsync.when(
      data: (name) => name ?? '',
      loading: () => 'Field Agent',
      error: (_, s) => 'Field Agent',
    );
    final appVersion = ref.watch(appVersionProvider);

    return Drawer(
      backgroundColor: AppTheme.backgroundWhite,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, hasInternet, agentName),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _DrawerItem(
                    icon: Icons.dashboard_outlined,
                    title: 'Dashboard',
                    onTap: () => Navigator.pop(context),
                  ),
                  if (EnvironmentConfig.isPortalRealm)
                    _DrawerItem(
                      icon: Icons.sync_rounded,
                      title: 'Sync operations',
                      onTap: () async {
                        final rootContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        Navigator.pop(context);
                        final operationName =
                            await showCertificationOperationSyncSheet(
                              rootContext,
                            );
                        if (operationName != null && rootContext.mounted) {
                          ScaffoldMessenger.of(rootContext)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '$operationName is ready for offline work.',
                                      ),
                                    ),
                                  ],
                                ),
                                backgroundColor: AppColors.secondary,
                                behavior: SnackBarBehavior.floating,
                                margin: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            );
                        }
                      },
                    ),
                  _DrawerItem(
                    icon: Icons.storage_outlined,
                    title: 'Data Management',
                    onTap: () {
                      Navigator.pop(context);
                      context.push(Routes.settings);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.info_outline,
                    title: 'About',
                    onTap: () => _showAbout(context, appVersion),
                  ),
                  const Divider(height: 1),
                  const _ServerSection(),
                ],
              ),
            ),
            const Divider(height: 1),
            _DrawerItem(
              icon: Icons.logout,
              title: 'Logout',
              color: AppColors.destructive,
              onTap: () => _showLogout(context, ref),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    bool hasInternet,
    String agentName,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primary,
                radius: 24,
                child: const Icon(Icons.person, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      agentName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          hasInternet ? Icons.wifi : Icons.wifi_off,
                          size: 14,
                          color: hasInternet
                              ? AppColors.success
                              : AppColors.destructive,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          hasInternet ? 'Online' : 'Offline',
                          style: TextStyle(
                            fontSize: 12,
                            color: hasInternet
                                ? AppColors.success
                                : AppColors.destructive,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context, String appVersion) {
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    Navigator.pop(context);
    showConfirmationDialog(
      context: rootContext,
      title: 'COPRA MIS Profiling',
      message:
          'Version $appVersion\n\n'
          'COPRA MIS Offline-first profiling and registration tool for field agents.',
      confirmLabel: 'OK',
      cancelLabel: null,
      icon: Icons.info_outline_rounded,
    );
  }

  Future<void> _showLogout(BuildContext context, WidgetRef ref) async {
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    final authNotifier = ref.read(authProvider.notifier);
    Navigator.pop(context);
    final confirmed = await showCustomBottomSheet<bool>(
      context: rootContext,
      child: LogoutConfirmationSheet(onConfirm: authNotifier.logout),
    );
    if (confirmed == true && rootContext.mounted) {
      rootContext.go(Routes.login);
    }
  }
}

class _ServerSection extends StatelessWidget {
  const _ServerSection();

  @override
  Widget build(BuildContext context) {
    final color = EnvironmentConfig.isLive
        ? AppColors.success
        : AppColors.primary;
    final environmentName = EnvironmentConfig.isLive
        ? 'Live server'
        : 'Demo server';

    return Semantics(
      label: 'Server environment: $environmentName',
      readOnly: true,
      child: ExcludeSemantics(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          leading: const Icon(
            Icons.dns_outlined,
            color: AppTheme.textSecondary,
            size: 22,
          ),
          title: const Text(
            'Server environment',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: Text(
            environmentName,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
          trailing: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppTheme.textSecondary),
      title: Text(
        title,
        style: TextStyle(
          color: color ?? AppTheme.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}

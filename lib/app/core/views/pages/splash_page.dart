import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:copramis_tool/app/core/config/environment_config.dart';
import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:copramis_tool/app/core/services/device_security/device_security_service.dart';
import 'package:copramis_tool/app/core/services/storage/secure_storage_service.dart';
import 'package:copramis_tool/app/core/services/database/local_account_workspace_service.dart';
import 'package:copramis_tool/app/core/providers/app_mode_provider.dart';
import 'package:copramis_tool/app/core/services/remote_config/app_update_config.dart';
import 'package:copramis_tool/app/core/services/remote_config/remote_config_service.dart';
import 'package:copramis_tool/app/core/views/widgets/app_update_sheet.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    );
    _controller.forward();
    _navigate();
  }

  Future<void> _navigate() async {
    final results = await Future.wait<Object?>([
      Future<void>.delayed(const Duration(seconds: 5)),
      ProfilingRemoteConfigService.getAppUpdateConfig(),
    ]);
    if (!mounted) return;
    final updateConfig = results[1] as AppUpdateConfig;
    if (updateConfig.isInMaintenance) {
      debugPrint('[UpdateFlow] Maintenance enabled; opening maintenance page');
      context.go(Routes.maintenance, extra: updateConfig);
      return;
    }
    if (updateConfig.requiresUpdate) {
      debugPrint('[UpdateFlow] Required update; opening blocking update page');
      context.go(Routes.updateRequired, extra: updateConfig);
      return;
    }
    if (updateConfig.hasOptionalUpdate) {
      debugPrint('[UpdateFlow] Optional update; opening update sheet');
      await showCustomBottomSheet<void>(
        context: context,
        child: AppUpdateSheet(config: updateConfig),
      );
      if (!mounted) return;
    }
    debugPrint('[UpdateFlow] No blocking update; continuing startup');
    ref.read(deviceSecurityStartupProvider.notifier).completeSplash();

    try {
      final storage = SecureStorageService();
      final isDeviceLoggedIn = await storage.isDeviceLoggedIn().timeout(
        const Duration(seconds: 4),
      );
      if (!mounted) return;
      if (!isDeviceLoggedIn) {
        context.go(Routes.login);
        return;
      }

      final activeRealm = await storage.getActiveAuthRealm();
      EnvironmentConfig.setActiveAuthRealm(activeRealm);

      final workspaceRestored = await LocalAccountWorkspaceService()
          .restoreSavedWorkspace();
      if (!mounted) return;
      if (!workspaceRestored) {
        context.go(Routes.login);
        return;
      }
      if (EnvironmentConfig.isPortalRealm) {
        await ref.read(appModeProvider.notifier).setMode(AppMode.growerPremise);
        if (!mounted) return;
        context.go(Routes.dashboard);
        return;
      }

      final hasSavedMode = await ref
          .read(appModeProvider.notifier)
          .hasSavedMode();
      if (!mounted) return;
      if (!hasSavedMode) {
        context.go(Routes.workspaceSelection);
        return;
      }

      final mode = await ref.read(appModeProvider.future);
      if (!mounted) return;
      context.go(
        mode == AppMode.stockTraceability
            ? Routes.stockDashboard
            : Routes.dashboard,
      );
    } catch (_) {
      if (mounted) context.go(Routes.login);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              Image.asset(
                'assets/images/copra_logo_brand.jpeg',
                width: 220,
                height: 220,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:copramis_tool/app/core/config/environment_config.dart';
import 'package:copramis_tool/app/core/services/auth/session_expiration_service.dart';
import 'package:copramis_tool/app/core/views/pages/splash_page.dart';
import 'package:copramis_tool/app/core/views/pages/app_update_blocked_page.dart';
import 'package:copramis_tool/app/core/services/remote_config/app_update_config.dart';
import 'package:copramis_tool/app/features/auth/views/pages/login_page.dart';
import 'package:copramis_tool/app/features/dashboard/views/pages/dashboard_home_page.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/pages/certification_registration_setup_page.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/offline_operation.dart';
import 'package:copramis_tool/app/features/grower_registration/views/pages/grower_registration_page.dart';
import 'package:copramis_tool/app/features/stock_traceability/models/stock_models.dart';
import 'package:copramis_tool/app/features/stock_traceability/views/pages/stock_add_event_page.dart';
import 'package:copramis_tool/app/features/stock_traceability/views/pages/stock_dashboard_page.dart';
import 'package:copramis_tool/app/features/stock_traceability/views/pages/stock_event_records_page.dart';
import 'package:copramis_tool/app/features/stock_traceability/views/pages/stock_schedule_create_page.dart';
import 'package:copramis_tool/app/features/stock_traceability/views/pages/stock_schedule_details_page.dart';
import 'package:copramis_tool/app/features/stock_traceability/views/pages/stock_schedule_list_page.dart';
import 'package:copramis_tool/app/features/stock_traceability/views/pages/stock_tracing_page.dart';
import 'package:copramis_tool/app/features/workspace/views/pages/workspace_selection_page.dart';
import 'package:copramis_tool/app/features/settings/views/pages/settings_page.dart';
import 'package:copramis_tool/app/features/error_resolution/views/pages/error_resolution_page.dart';
import 'package:copramis_tool/app/features/error_resolution/views/pages/failed_growers_page.dart';
import 'package:copramis_tool/app/features/error_resolution/views/pages/grower_fix_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Route path constants
abstract class Routes {
  static const String splash = '/';
  static const String login = '/login';
  static const String workspaceSelection = '/workspace-selection';
  static const String dashboard = '/dashboard';
  static const String certificationRegistrationSetup =
      '/certification-registration-setup';
  static const String stockDashboard = '/stock-dashboard';
  static const String stockTracing = '/stock-tracing';
  static const String stockEventRecords = '/stock-event-records';
  static const String stockAddEvent = '/stock-add-event';
  static const String stockScheduleCreate = '/stock-schedule-create';
  static const String stockScheduleList = '/stock-schedule-list';
  static const String stockScheduleDetails = '/stock-schedule-details';
  static const String growerRegistration = '/grower-registration';
  static const String settings = '/settings';
  static const String errorResolution = '/error-resolution';
  static const String updateRequired = '/update-required';
  static const String maintenance = '/maintenance';

  /// List of all ERROR-status grower registrations.
  static const String failedGrowers = '/failed-growers';

  /// Single-page form to fix a specific ERROR registration.
  /// Pass the registration [int] id via GoRouter `extra`.
  static const String growerFix = '/grower-fix';
}

/// GoRouter provider
final appRouterProvider = Provider<GoRouter>((ref) {
  String? backofficeOnlyRedirect(BuildContext context, GoRouterState state) {
    return EnvironmentConfig.isPortalRealm ? Routes.dashboard : null;
  }

  return GoRouter(
    initialLocation: Routes.splash,
    debugLogDiagnostics: true,
    refreshListenable: SessionExpirationService.instance,
    redirect: (context, state) {
      if (SessionExpirationService.instance.isExpired &&
          state.matchedLocation != Routes.login) {
        return '${Routes.login}?reason=session_expired';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        name: 'splash',
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: Routes.login,
        name: 'login',
        builder: (context, state) => LoginPage(
          showSessionExpiredMessage:
              state.uri.queryParameters['reason'] == 'session_expired',
        ),
      ),
      GoRoute(
        path: Routes.updateRequired,
        builder: (context, state) =>
            AppUpdateBlockedPage(config: state.extra! as AppUpdateConfig),
      ),
      GoRoute(
        path: Routes.maintenance,
        builder: (context, state) =>
            AppUpdateBlockedPage(config: state.extra! as AppUpdateConfig),
      ),
      GoRoute(
        path: Routes.workspaceSelection,
        name: 'workspace-selection',
        redirect: backofficeOnlyRedirect,
        builder: (context, state) => const WorkspaceSelectionPage(),
      ),
      GoRoute(
        path: Routes.dashboard,
        name: 'dashboard',
        builder: (context, state) => const DashboardHomePage(),
      ),
      GoRoute(
        path: Routes.certificationRegistrationSetup,
        name: 'certification-registration-setup',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is CertificationRegistrationLaunch) {
            return CertificationRegistrationSetupPage(
              operation: extra.operation,
              draft: extra.draft,
              references: extra.references,
            );
          }
          return CertificationRegistrationSetupPage(
            operation: extra as OfflineOperation,
          );
        },
      ),
      GoRoute(
        path: Routes.stockDashboard,
        name: 'stock-dashboard',
        redirect: backofficeOnlyRedirect,
        builder: (context, state) => const StockDashboardPage(),
      ),
      GoRoute(
        path: Routes.stockTracing,
        name: 'stock-tracing',
        redirect: backofficeOnlyRedirect,
        builder: (context, state) => const StockTracingPage(),
      ),
      GoRoute(
        path: Routes.stockEventRecords,
        name: 'stock-event-records',
        redirect: backofficeOnlyRedirect,
        builder: (context, state) =>
            StockEventRecordsPage(event: state.extra as StockEventType),
      ),
      GoRoute(
        path: Routes.stockAddEvent,
        name: 'stock-add-event',
        redirect: backofficeOnlyRedirect,
        builder: (context, state) =>
            StockAddEventPage(event: state.extra as StockEventType),
      ),
      GoRoute(
        path: Routes.stockScheduleCreate,
        name: 'stock-schedule-create',
        redirect: backofficeOnlyRedirect,
        builder: (context, state) => const StockScheduleCreatePage(),
      ),
      GoRoute(
        path: Routes.stockScheduleList,
        name: 'stock-schedule-list',
        redirect: backofficeOnlyRedirect,
        builder: (context, state) => const StockScheduleListPage(),
      ),
      GoRoute(
        path: Routes.stockScheduleDetails,
        name: 'stock-schedule-details',
        redirect: backofficeOnlyRedirect,
        builder: (context, state) =>
            StockScheduleDetailsPage(scheduleId: state.extra as String),
      ),
      GoRoute(
        path: Routes.growerRegistration,
        name: 'grower-registration',
        builder: (context, state) =>
            GrowerRegistrationPage(editRegistrationId: state.extra as int?),
      ),
      GoRoute(
        path: Routes.settings,
        name: 'settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: Routes.errorResolution,
        name: 'error-resolution',
        builder: (context, state) => const ErrorResolutionPage(),
      ),
      GoRoute(
        path: Routes.failedGrowers,
        name: 'failed-growers',
        builder: (context, state) => const FailedGrowersPage(),
      ),
      GoRoute(
        path: Routes.growerFix,
        name: 'grower-fix',
        builder: (context, state) {
          final id = state.extra as int;
          return GrowerFixPage(registrationId: id);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text(
          'Page not found: ${state.uri}',
          style: const TextStyle(fontSize: 16),
        ),
      ),
    ),
  );
});

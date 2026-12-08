import 'package:copramis_tool/app/core/config/environment_config.dart';
import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:copramis_tool/app/core/services/storage/secure_storage_service.dart';
import 'package:copramis_tool/app/core/services/third_party/firebase_service.dart';
import 'package:copramis_tool/app/core/views/widgets/device_security_gate.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/views/widgets/app_lifecycle_observer.dart';
import 'package:copramis_tool/app/shared/services/map_tile_cache_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SecureStorageService().migrateIosKeychainItemsToDeviceOnly();

  // Load environment configuration
  await EnvironmentConfig.load();
  await FirebaseService.initialize();
  debugPrint(
    '[Config] Certification v2 base: ${EnvironmentConfig.certificationBaseUrl}',
  );

  // Initialize map tile cache for offline maps
  await MapTileCacheService.instance.initialize();

  // Set system overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Lock portrait orientation
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  runApp(const ProviderScope(child: CopramIsProfilingApp()));
}

class CopramIsProfilingApp extends ConsumerStatefulWidget {
  const CopramIsProfilingApp({super.key});

  @override
  ConsumerState<CopramIsProfilingApp> createState() =>
      _CopramIsProfilingAppState();
}

class _CopramIsProfilingAppState extends ConsumerState<CopramIsProfilingApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = ref.read(appRouterProvider);
  }

  @override
  Widget build(BuildContext context) {
    return AppLifecycleObserver(
      child: MaterialApp.router(
        title: 'COPRAMIS Profiling Tool',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
        builder: (context, child) =>
            DeviceSecurityGate(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

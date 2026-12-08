import 'package:copramis_tool/app/core/config/environment_config.dart';
import 'package:copramis_tool/app/core/providers/app_info_provider.dart';
import 'package:copramis_tool/app/core/providers/internet_status_stream_provider.dart';
import 'package:copramis_tool/app/core/providers/sync_providers.dart';
import 'package:copramis_tool/app/shared/widgets/app_drawer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(dotenv.clean);

  Future<void> pumpDrawer(
    WidgetTester tester, {
    required String environment,
  }) async {
    dotenv.testLoad(fileInput: 'ENVIRONMENT=$environment');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hasInternetConnectionProvider.overrideWithValue(true),
          agentNameProvider.overrideWith((ref) async => 'Test Agent'),
          appVersionProvider.overrideWithValue('1.0.0'),
        ],
        child: const MaterialApp(home: Scaffold(body: AppDrawer())),
      ),
    );
    await tester.pump();
  }

  testWidgets('drawer shows DEMO for development environment', (tester) async {
    await pumpDrawer(tester, environment: 'development');

    expect(EnvironmentConfig.isLive, isFalse);
    expect(EnvironmentConfig.serverLabel, 'DEMO');
    expect(find.text('Server environment'), findsOneWidget);
    expect(find.text('Demo server'), findsOneWidget);
    expect(find.text('Live server'), findsNothing);
  });

  testWidgets('drawer shows LIVE for production environment', (tester) async {
    await pumpDrawer(tester, environment: 'production');

    expect(EnvironmentConfig.isLive, isTrue);
    expect(EnvironmentConfig.serverLabel, 'LIVE');
    expect(find.text('Server environment'), findsOneWidget);
    expect(find.text('Live server'), findsOneWidget);
    expect(find.text('Demo server'), findsNothing);
  });

  test('invalid environment safely defaults to DEMO', () {
    dotenv.testLoad(fileInput: 'ENVIRONMENT=unexpected');

    expect(EnvironmentConfig.current, Environment.development);
    expect(EnvironmentConfig.serverLabel, 'DEMO');
  });
}

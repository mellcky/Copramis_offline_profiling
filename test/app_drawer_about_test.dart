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

  testWidgets('About uses the reusable informational dialog', (tester) async {
    dotenv.testLoad(fileInput: 'ENVIRONMENT=development');
    final scaffoldKey = GlobalKey<ScaffoldState>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hasInternetConnectionProvider.overrideWithValue(true),
          agentNameProvider.overrideWith((ref) async => 'Test Agent'),
          appVersionProvider.overrideWithValue('1.2.3'),
        ],
        child: MaterialApp(
          home: Scaffold(
            key: scaffoldKey,
            drawer: const AppDrawer(),
            body: const SizedBox.shrink(),
          ),
        ),
      ),
    );

    scaffoldKey.currentState!.openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('COPRA MIS Profiling'), findsOneWidget);
    expect(
      find.text(
        'Version 1.2.3\n\n'
        'COPRA MIS Offline-first profiling and registration tool for field agents.',
      ),
      findsOneWidget,
    );
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
  });
}

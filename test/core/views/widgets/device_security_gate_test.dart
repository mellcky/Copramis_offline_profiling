import 'package:copramis_tool/app/core/services/device_security/device_security_service.dart';
import 'package:copramis_tool/app/core/views/widgets/device_security_gate.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildPage(DeviceSecurityAssessment assessment) {
    return MaterialApp(
      home: DeviceSecurityBlockedPage(
        assessment: assessment,
        isChecking: false,
        onCheckAgain: () {},
        onOpenSecuritySettings: assessment.canOpenSecuritySettings
            ? () {}
            : null,
      ),
    );
  }

  testWidgets('shows the shared Android warning UI and actions', (
    tester,
  ) async {
    final assessment = DeviceSecurityAssessment.fromPlatformResult(const {
      'issues': ['developerOptions', 'usbDebugging'],
    }, enforcementEnabled: true);

    await tester.pumpWidget(buildPage(assessment));

    expect(find.text('Developer options detected'), findsOneWidget);
    expect(find.text('Open settings'), findsOneWidget);
    expect(find.text('Check again'), findsOneWidget);
    expect(find.text('Call us toll-free 0800 117 777'), findsOneWidget);
    expect(find.byType(SharedButton), findsNWidgets(2));
  });

  testWidgets('reuses the page for iOS without an Android settings action', (
    tester,
  ) async {
    final assessment = DeviceSecurityAssessment.fromPlatformResult(const {
      'issues': ['compromisedDevice'],
    }, enforcementEnabled: true);

    await tester.pumpWidget(buildPage(assessment));

    expect(find.text('Modified device detected'), findsOneWidget);
    expect(find.text('Open settings'), findsNothing);
    expect(find.text('Check again'), findsOneWidget);
    expect(find.byType(SharedButton), findsOneWidget);
  });
}

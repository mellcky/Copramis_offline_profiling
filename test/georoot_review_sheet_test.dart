import 'dart:convert';

import 'package:copramis_tool/app/features/certification_offline_v2/georoot/domain/georoot_boundary_models.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/georoot/review/georoot_editor_review.dart';
import 'package:copramis_tool/app/features/grower_registration/views/widgets/farm_boundary_card.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
// The fake implements the same platform boundary used by webview_flutter.
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();
  late JavaScriptChannelParams channel;
  String? loadedAsset;
  String? loadedHtml;
  final scripts = <String>[];

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {
    channel = params;
  }

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}
  @override
  Future<void> loadFlutterAsset(String key) async => loadedAsset = key;
  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async =>
      loadedHtml = html;
  @override
  Future<void> runJavaScript(String javaScript) async =>
      scripts.add(javaScript);

  void send(Map<String, Object?> payload) {
    channel.onMessageReceived(JavaScriptMessage(message: jsonEncode(payload)));
  }
}

class _Delegate extends PlatformNavigationDelegate {
  _Delegate(super.params) : super.implementation();
  late PageEventCallback finished;
  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback callback,
  ) async {}
  @override
  Future<void> setOnPageFinished(PageEventCallback callback) async =>
      finished = callback;
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async {}
}

class _WebView extends PlatformWebViewWidget {
  _WebView(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const ColoredBox(color: Colors.white);
}

class _Platform extends WebViewPlatform {
  late _Controller controller;
  late _Delegate delegate;
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => controller = _Controller(params);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => delegate = _Delegate(params);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _WebView(params);
}

void main() {
  const points = [
    BoundaryPoint(latitude: -6, longitude: 35),
    BoundaryPoint(latitude: -6, longitude: 35.002),
    BoundaryPoint(latitude: -6.002, longitude: 35.002),
  ];
  const ring = [
    [35, -6],
    [35.002, -6],
    [35.002, -6.002],
    [35, -6],
  ];
  late _Platform platform;
  GeoRootBoundaryCaptureResult? result;
  bool returned = false;

  setUp(() {
    platform = _Platform();
    WebViewPlatform.instance = platform;
    result = null;
    returned = false;
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showGeoRootBoundaryReview(
                  context: context,
                  existingPoints: points,
                );
                returned = true;
              },
              child: const Text('Review'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Review'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Asset bundle reads use real asynchronous file I/O in widget tests.
    for (
      var attempt = 0;
      attempt < 100 && platform.controller.loadedHtml == null;
      attempt++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(platform.controller.loadedHtml, isNotNull);
    platform.delegate.finished('about:blank');
    await tester.pumpAndSettle();
  }

  testWidgets('uses the custom sheet, loads coordinates, and Close cancels', (
    tester,
  ) async {
    await open(tester);
    expect(find.byType(SheetShape), findsOneWidget);
    expect(find.byType(SheetDragHandle), findsOneWidget);
    expect(platform.controller.loadedAsset, isNull);
    expect(
      platform.controller.loadedHtml,
      contains('Duplicate points detected: points '),
    );
    expect(platform.controller.loadedHtml, isNot(contains('<script src=')));
    expect(
      platform.controller.loadedHtml,
      isNot(contains('<link rel="stylesheet"')),
    );
    expect(
      platform.controller.scripts.single,
      contains('[[35.0,-6.0],[35.002,-6.0],[35.002,-6.002]]'),
    );
    await tester.tap(find.byTooltip('Close without applying'));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result, isNull);
  });

  testWidgets('only accepts checked coordinates and rejects stale validation', (
    tester,
  ) async {
    await open(tester);
    final signature = jsonEncode(ring);
    platform.controller.send({
      'type': 'validation',
      'valid': true,
      'issues': [],
      'signature': signature,
    });
    platform.controller.send({'type': 'dirty'});
    platform.controller.send({
      'type': 'apply',
      'coordinates': ring,
      'signature': signature,
    });
    await tester.pumpAndSettle();
    expect(returned, isFalse);
    expect(
      find.text('Check and resolve the boundary issues before applying it.'),
      findsOneWidget,
    );

    platform.controller.send({
      'type': 'validation',
      'valid': true,
      'issues': [],
      'signature': signature,
    });
    platform.controller.send({
      'type': 'apply',
      'coordinates': [
        [35, -6],
        [36, -6],
        [35.002, -6.002],
        [35, -6],
      ],
      'signature': signature,
    });
    await tester.pumpAndSettle();
    expect(returned, isFalse);
    expect(find.text('The boundary changed. Check it again.'), findsOneWidget);

    platform.controller.send({
      'type': 'apply',
      'coordinates': ring,
      'signature': signature,
    });
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result!.points.length, 3);
    expect(result!.points.first.longitude, 35);
    expect(result!.validation.isValid, isTrue);
  });

  testWidgets('landscape sheet fits and back dismisses without applying', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await open(tester);
    expect(tester.takeException(), isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result, isNull);
  });

  testWidgets('dragging the sheet handle cancels without applying', (
    tester,
  ) async {
    await open(tester);
    final handle = find
        .ancestor(
          of: find.byType(SheetDragHandle),
          matching: find.byType(GestureDetector),
        )
        .first;
    await tester.drag(handle, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result, isNull);
  });
}

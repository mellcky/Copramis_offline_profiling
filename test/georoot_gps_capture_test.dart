import 'dart:async';

import 'package:copramis_tool/app/features/grower_registration/views/widgets/farm_boundary_card.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _StationaryGps extends GeolocatorPlatform {
  final updates = StreamController<Position>.broadcast();
  Completer<Position>? pendingPosition;
  int positionRequests = 0;
  Position position = Position(
    longitude: 35,
    latitude: -6,
    timestamp: DateTime(2026, 12, 11),
    accuracy: 100,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );

  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;
  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positionRequests++;
    return pendingPosition == null ? position : await pendingPosition!.future;
  }

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) =>
      updates.stream;

  void move(double latitude, double longitude) {
    position = Position(
      longitude: longitude,
      latitude: latitude,
      timestamp: DateTime(2026, 12, 14),
      accuracy: 100,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
    updates.add(position);
  }
}

void main() {
  const duplicateMessage =
      'Point already captured. Move at least 3 metres from existing corners.';

  Future<_StationaryGps> mountCapture(
    WidgetTester tester, {
    List<BoundaryPoint> existingPoints = const [],
  }) async {
    final previous = GeolocatorPlatform.instance;
    final gps = _StationaryGps();
    GeolocatorPlatform.instance = gps;
    addTearDown(() async {
      GeolocatorPlatform.instance = previous;
      await gps.updates.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoundaryMapCaptureSheet(
            existingPoints: existingPoints,
            showHeader: false,
            closeOnSave: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return gps;
  }

  testWidgets('rapid taps and later stationary taps add only one corner', (
    tester,
  ) async {
    await mountCapture(tester);
    // Invoke the same callback before a rebuild, as queued taps can do.
    final capture = tester
        .widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Add Point'),
        )
        .onPressed!;
    capture();
    capture();
    capture();
    await tester.pumpAndSettle();
    expect(find.text('1 point'), findsOneWidget);
    expect(find.text(duplicateMessage), findsOneWidget);
    await tester.tap(find.text('Add Point'));
    await tester.pumpAndSettle();
    expect(find.text('1 point'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Done'))
          .onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('rejects nearby and earlier corners; undo allows recapture', (
    tester,
  ) async {
    final gps = await mountCapture(tester);
    await tester.tap(find.text('Add Point'));
    await tester.pumpAndSettle();
    // Roughly two metres from the first corner.
    gps.move(-5.999982, 35);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Point'));
    await tester.pumpAndSettle();
    expect(find.text('1 point'), findsOneWidget);
    expect(find.text(duplicateMessage), findsOneWidget);
    // Just over three metres from the first corner is allowed.
    gps.move(-5.999972, 35);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Point'));
    await tester.pumpAndSettle();
    expect(find.text('2 points'), findsOneWidget);
    expect(find.text(duplicateMessage), findsNothing);
    gps.move(-6, 35);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Point'));
    await tester.pumpAndSettle();
    expect(find.text('2 points'), findsOneWidget);
    expect(find.text(duplicateMessage), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text(duplicateMessage), findsNothing);
    gps.move(-5.999972, 35);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Point'));
    await tester.pumpAndSettle();
    expect(find.text('2 points'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('only one GPS request runs while capture is pending', (
    tester,
  ) async {
    final gps = await mountCapture(tester);
    // The default map centre forces an explicit GPS request instead of the
    // cached-location shortcut; low accuracy avoids the live-stream shortcut.
    gps.move(-6.369028, 34.888822);
    await tester.pumpAndSettle();
    final pending = Completer<Position>();
    gps.pendingPosition = pending;
    final previousRequests = gps.positionRequests;
    final capture = tester
        .widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Add Point'),
        )
        .onPressed!;
    capture();
    capture();
    await tester.pump();
    expect(gps.positionRequests, previousRequests + 1);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Capturing...'),
          )
          .onPressed,
      isNull,
    );
    pending.complete(gps.position);
    await tester.pumpAndSettle();
    expect(find.text('1 point'), findsOneWidget);
    expect(find.text('Add Point'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('checks corners loaded from an existing boundary', (
    tester,
  ) async {
    await mountCapture(
      tester,
      existingPoints: const [BoundaryPoint(latitude: -6, longitude: 35)],
    );
    await tester.tap(find.text('Add Point'));
    await tester.pumpAndSettle();
    expect(find.text('1 point'), findsOneWidget);
    expect(find.text(duplicateMessage), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'distinct low-accuracy GPS points reach review; cancelling keeps capture editable',
    (tester) async {
      final previous = GeolocatorPlatform.instance;
      final gps = _StationaryGps();
      GeolocatorPlatform.instance = gps;
      addTearDown(() async {
        GeolocatorPlatform.instance = previous;
        await gps.updates.close();
      });
      List<BoundaryPoint>? reviewed;
      List<BoundaryPoint>? saved;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BoundaryMapCaptureSheet(
              existingPoints: const [],
              showHeader: false,
              closeOnSave: false,
              onReview: (points) async {
                reviewed = points;
                return null;
              },
              onSaved: (points) => saved = points,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 3; i++) {
        gps.move(-6 + i * 0.0001, 35 + (i == 2 ? 0.0001 : 0));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add Point'));
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('GPS accuracy'), findsNothing);
      expect(find.text('Points are very close'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Review'))
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      expect(reviewed, hasLength(3));
      expect(
        reviewed!.map((p) => '${p.latitude},${p.longitude}').toSet(),
        hasLength(3),
      );
      expect(saved, isNull);
      expect(find.text('Add Point'), findsOneWidget);
      expect(find.textContaining('distinct corners'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}

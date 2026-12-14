import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:copramis_tool/app/features/certification_offline_v2/georoot/domain/georoot_boundary_models.dart';
import 'package:copramis_tool/app/features/grower_registration/views/widgets/farm_boundary_card.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// One-farm GeoRoots Editor review. The Flutter draft remains the only
/// persisted record; this surface simply returns an accepted Polygon.
Future<GeoRootBoundaryCaptureResult?> showGeoRootBoundaryReview({
  required BuildContext context,
  required List<BoundaryPoint> existingPoints,
}) {
  final media = MediaQuery.of(context);
  return showCustomBottomSheet<GeoRootBoundaryCaptureResult>(
    context: context,
    fixedHeight: math.max(
      0.0,
      math.min(
        media.size.height * .94,
        media.size.height - media.padding.top - 40,
      ),
    ),
    child: GeoRootEditorReviewSheet(existingPoints: existingPoints),
  );
}

class GeoRootEditorReviewSheet extends StatefulWidget {
  const GeoRootEditorReviewSheet({super.key, required this.existingPoints});

  final List<BoundaryPoint> existingPoints;

  @override
  State<GeoRootEditorReviewSheet> createState() =>
      _GeoRootEditorReviewSheetState();
}

class _GeoRootEditorReviewSheetState extends State<GeoRootEditorReviewSheet> {
  late final WebViewController _controller;
  GeoRootBoundaryValidation? _validation;
  String? _checkedSignature;
  String? _error;
  bool _pageReady = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'CopraFarmBoundaryEditorChannel',
        onMessageReceived: _receiveEditorMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) =>
              !request.isMainFrame || request.url == 'about:blank'
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onPageFinished: (_) async {
            if (!mounted) return;
            _pageReady = true;
            await _loadExistingBoundary();
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame != true) return;
            setState(() {
              _loading = false;
              _error =
                  'Unable to load the boundary editor. Close and try again.';
            });
          },
        ),
      );
    unawaited(_loadEditorAssets());
  }

  Future<void> _loadEditorAssets() async {
    const directory = 'assets/georoot/editor/';
    const styles = ['leaflet.css', 'copra-editor.css'];
    const scripts = [
      'turf.min.js',
      'leaflet.js',
      'copra-boundary-rules.js',
      'copra-editor-bridge.js',
    ];
    try {
      // Android asset URLs otherwise keep serving the installed APK's old
      // scripts after reload, even when Flutter is running updated Dart code.
      final files = ['georoots-editor.html', ...styles, ...scripts];
      final contents = await Future.wait(
        files.map(
          (file) => rootBundle.loadString('$directory$file', cache: false),
        ),
      );
      var html = contents.first;
      for (var index = 0; index < styles.length; index++) {
        html = html.replaceFirst(
          '<link rel="stylesheet" href="${styles[index]}">',
          '<style>${contents[index + 1]}</style>',
        );
      }
      for (var index = 0; index < scripts.length; index++) {
        final source = contents[1 + styles.length + index].replaceAll(
          '</script',
          r'<\/script',
        );
        html = html.replaceFirst(
          '<script src="${scripts[index]}"></script>',
          '<script>$source</script>',
        );
      }
      if (!mounted) return;
      await _controller.loadHtmlString(html);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Unable to load the boundary editor assets. Close and try again.';
      });
    }
  }

  Future<void> _loadExistingBoundary() async {
    if (!_pageReady) return;
    final coordinates = widget.existingPoints
        .map((point) => <double>[point.longitude, point.latitude])
        .toList(growable: false);
    try {
      await _controller.runJavaScript(
        'window.CopraFarmBoundaryEditor.loadExisting(${jsonEncode(coordinates)});',
      );
      if (mounted) setState(() => _loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to open this boundary. Close and check the captured corners.';
      });
    }
  }

  void _receiveEditorMessage(JavaScriptMessage message) {
    if (!mounted) return;
    try {
      final payload = jsonDecode(message.message) as Map<String, dynamic>;
      switch (payload['type']) {
        case 'dirty':
          if (_validation != null) {
            setState(() {
              _validation = null;
              _checkedSignature = null;
            });
          }
        case 'validation':
          setState(() {
            _validation = GeoRootBoundaryValidation.fromJson(
              payload,
              checkedByEditor: true,
            );
            _checkedSignature = payload['signature'] as String?;
            _error = null;
          });
        case 'apply':
          final points = _pointsFromRing(payload['coordinates']);
          final validation = _validation;
          if (validation == null ||
              !validation.isValid ||
              _checkedSignature == null ||
              payload['signature'] != _checkedSignature) {
            throw const FormatException(
              'Check and resolve the boundary issues before applying it.',
            );
          }
          final checkedPoints = _pointsFromRing(jsonDecode(_checkedSignature!));
          if (points.length != checkedPoints.length ||
              Iterable<int>.generate(points.length).any(
                (index) =>
                    points[index].latitude != checkedPoints[index].latitude ||
                    points[index].longitude != checkedPoints[index].longitude,
              )) {
            throw const FormatException(
              'The boundary changed. Check it again.',
            );
          }
          Navigator.pop(
            context,
            GeoRootBoundaryCaptureResult(
              points: points,
              validation: validation,
            ),
          );
      }
    } catch (error) {
      setState(
        () => _error = error is FormatException
            ? error.message
            : 'GeoRoots could not return a valid farm boundary.',
      );
    }
  }

  List<BoundaryPoint> _pointsFromRing(Object? value) {
    if (value is! List || value.length < 4) {
      throw const FormatException('A farm boundary needs at least 3 corners.');
    }
    final openRing = value.cast<List>().sublist(0, value.length - 1);
    final first = value.first;
    final last = value.last;
    if (first is! List ||
        last is! List ||
        first.length < 2 ||
        last.length < 2 ||
        first[0] != last[0] ||
        first[1] != last[1]) {
      throw const FormatException('The boundary ring must be closed.');
    }
    final points = openRing
        .map((coordinate) {
          if (coordinate.length < 2 ||
              coordinate[0] is! num ||
              coordinate[1] is! num ||
              !(coordinate[0] as num).isFinite ||
              !(coordinate[1] as num).isFinite ||
              (coordinate[0] as num).abs() > 180 ||
              (coordinate[1] as num).abs() > 90) {
            throw const FormatException(
              'The boundary has invalid coordinates.',
            );
          }
          return BoundaryPoint(
            longitude: (coordinate[0] as num).toDouble(),
            latitude: (coordinate[1] as num).toDouble(),
          );
        })
        .toList(growable: false);
    if (points.map((p) => '${p.longitude},${p.latitude}').toSet().length !=
        points.length) {
      throw const FormatException('Boundary corners must be distinct.');
    }
    return points;
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Review boundary',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            IconButton(
              tooltip: 'Close without applying',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
      Expanded(
        child: Stack(
          children: [
            WebViewWidget(
              controller: _controller,
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<OneSequenceGestureRecognizer>(
                  () => EagerGestureRecognizer(),
                ),
              },
            ),
            if (_loading)
              const Positioned.fill(
                child: ColoredBox(
                  color: Colors.white,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
      if (_error != null)
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 80),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
        ),
    ],
  );
}

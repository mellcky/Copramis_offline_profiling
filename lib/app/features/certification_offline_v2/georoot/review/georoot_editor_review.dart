import 'dart:convert';

import 'package:copramis_tool/app/features/certification_offline_v2/georoot/domain/georoot_boundary_models.dart';
import 'package:copramis_tool/app/features/grower_registration/views/widgets/farm_boundary_card.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// One-farm GeoRoots Editor review. The Flutter draft remains the only
/// persisted record; this surface simply returns an accepted Polygon.
class GeoRootEditorReviewPage extends StatefulWidget {
  const GeoRootEditorReviewPage({super.key, required this.existingPoints});

  final List<BoundaryPoint> existingPoints;

  @override
  State<GeoRootEditorReviewPage> createState() =>
      _GeoRootEditorReviewPageState();
}

class _GeoRootEditorReviewPageState extends State<GeoRootEditorReviewPage> {
  late final WebViewController _controller;
  GeoRootBoundaryValidation? _validation;
  String? _checkedSignature;
  String? _error;
  bool _pageReady = false;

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
          onPageFinished: (_) async {
            _pageReady = true;
            await _loadExistingBoundary();
          },
        ),
      )
      ..loadFlutterAsset('assets/georoot/editor/georoots-editor.html');
  }

  Future<void> _loadExistingBoundary() async {
    if (!_pageReady) return;
    final coordinates = widget.existingPoints
        .map((point) => <double>[point.longitude, point.latitude])
        .toList(growable: false);
    await _controller.runJavaScript(
      'window.CopraFarmBoundaryEditor.loadExisting(${jsonEncode(coordinates)});',
    );
  }

  void _receiveEditorMessage(JavaScriptMessage message) {
    try {
      final payload = jsonDecode(message.message) as Map<String, dynamic>;
      switch (payload['type']) {
        case 'dirty':
          if (_validation != null) {
            setState(() { _validation = null; _checkedSignature = null; });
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
          if (validation == null || !validation.isValid ||
              _checkedSignature == null || payload['signature'] != _checkedSignature) {
            throw const FormatException(
              'Check and resolve the boundary issues before applying it.',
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
    final points = openRing
        .map((coordinate) {
          if (coordinate.length < 2 ||
              coordinate[0] is! num ||
              coordinate[1] is! num) {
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
    if (points.length < 3) {
      throw const FormatException('A farm boundary needs at least 3 corners.');
    }
    return points;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Review farm boundary')),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              _validation == null
                  ? 'Tap Edit points and select the boundary to adjust its corners. Check it before applying.'
                  : _validation!.isValid
                  ? 'Boundary check passed. Apply it when you are satisfied.'
                  : 'Resolve the listed geometry issues before applying.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
          if (_validation?.issues.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                _validation!.issues.join('\n'),
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
        ],
      ),
    ),
  );
}

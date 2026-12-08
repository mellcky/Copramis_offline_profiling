/// Farm Boundary Card Widget
/// Entry card and map-based GPS capture for farm boundary
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/themes/app_theme.dart';
import '../../../../core/utils/geojson_helper.dart';
import '../../../../shared/services/map_tile_cache_service.dart';
import '../../../../shared/widgets/modals/modal_sheet.dart';

/// Boundary point model for farm coordinates
class BoundaryPoint {
  final double latitude;
  final double longitude;
  final int? order;

  const BoundaryPoint({
    required this.latitude,
    required this.longitude,
    this.order,
  });

  int get index => (order ?? 0) + 1;

  LatLng toLatLng() => LatLng(latitude, longitude);

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    if (order != null) 'order': order,
  };

  factory BoundaryPoint.fromLatLng(LatLng latLng, {int? order}) =>
      BoundaryPoint(
        latitude: latLng.latitude,
        longitude: latLng.longitude,
        order: order,
      );

  /// Convert list of BoundaryPoints to GeoJSON Polygon format
  static Map<String, dynamic> toGeoJson(List<BoundaryPoint> points) {
    final pointData = points
        .map(
          (p) =>
              BoundaryPointData(latitude: p.latitude, longitude: p.longitude),
        )
        .toList();
    return GeoJsonHelper.fromBoundaryPoints(pointData);
  }
}

// ---------------------------------------------------------------------------
// Entry card
// ---------------------------------------------------------------------------

/// Farm boundary capture card - entry point widget
class FarmBoundaryCard extends StatefulWidget {
  final List<BoundaryPoint> points;
  final ValueChanged<List<BoundaryPoint>> onBoundaryChanged;

  /// When non-null, shows a red border and error text below the card.
  final String? errorText;

  const FarmBoundaryCard({
    this.points = const [],
    required this.onBoundaryChanged,
    this.errorText,
    super.key,
  });

  @override
  State<FarmBoundaryCard> createState() => _FarmBoundaryCardState();
}

class _FarmBoundaryCardState extends State<FarmBoundaryCard> {
  List<BoundaryPoint> _points = [];

  @override
  void initState() {
    super.initState();
    _points = List.from(widget.points);
  }

  bool get _isValid => _points.length >= 3;

  Future<void> _openCaptureSheet() async {
    final sheetHeight = MediaQuery.of(context).size.height * 0.90;
    final result = await showCustomBottomSheet<List<BoundaryPoint>>(
      context: context,
      showDragHandle: false,
      fixedHeight: sheetHeight,
      child: BoundaryMapCaptureSheet(existingPoints: _points),
    );
    if (result != null) {
      setState(() => _points = result);
      widget.onBoundaryChanged(_points);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && !_isValid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _openCaptureSheet,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _isValid ? Colors.green.shade50 : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _isValid
                    ? Colors.green
                    : hasError
                    ? Colors.red
                    : Colors.grey.shade300,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                _buildIcon(),
                const SizedBox(width: 16),
                Expanded(child: _buildContent()),
                Icon(
                  Icons.chevron_right,
                  color: _isValid ? Colors.green : Colors.grey,
                ),
              ],
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 16),
            child: Text(
              widget.errorText!,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildIcon() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: _isValid
            ? Colors.green.withValues(alpha: 0.2)
            : AppTheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        _isValid ? Icons.check_circle : Icons.map_outlined,
        color: _isValid ? Colors.green : AppTheme.primary,
        size: 24,
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Farm Boundary',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          _isValid
              ? '${_points.length} points marked'
              : 'Tap to capture farm points',
          style: TextStyle(
            fontSize: 14,
            color: _isValid ? Colors.green.shade700 : Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Capture sheet
// ---------------------------------------------------------------------------

/// Map-based boundary capture sheet
class BoundaryMapCaptureSheet extends StatefulWidget {
  final List<BoundaryPoint> existingPoints;
  final ValueChanged<List<BoundaryPoint>>? onSaved;
  final bool closeOnSave;
  final bool showHeader;
  /// Optional review gate used by Certification V2; legacy callers are unchanged.
  final Future<List<BoundaryPoint>?> Function(List<BoundaryPoint>)? onReview;

  const BoundaryMapCaptureSheet({
    required this.existingPoints,
    this.onSaved,
    this.closeOnSave = true,
    this.showHeader = true,
    this.onReview,
    super.key,
  });

  @override
  State<BoundaryMapCaptureSheet> createState() =>
      _BoundaryMapCaptureSheetState();
}

class _BoundaryMapCaptureSheetState extends State<BoundaryMapCaptureSheet> {
  final MapController _mapController = MapController();
  List<BoundaryPoint> _points = [];
  LatLng? _currentLocation;
  double _currentAccuracy = 0;
  bool _isCapturing = false;
  bool _isLoadingLocation = true;
  bool _isWarmingUp = false;
  String? _error;
  String? _proximityWarning;
  bool _reviewing = false;
  bool _followUser = true;
  Position? _lastStreamPosition;

  StreamSubscription<Position>? _positionStream;

  // Default to Tanzania centre if GPS fails
  static const _defaultCenter = LatLng(-6.369028, 34.888822);
  static const _defaultZoom = 18.0;

  @override
  void initState() {
    super.initState();
    _points = List.from(widget.existingPoints);
    _initializeLocation();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  // ── location init ─────────────────────────────────────────────────────────

  Future<void> _initializeLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _isWarmingUp = false;
    });

    final hasPermission = await _checkAndRequestPermission();
    if (!hasPermission) return;

    // Warm-up GPS with lower accuracy to prime the hardware quickly.
    // Using bestForNavigation here on Android 16 always times out on cold
    // start and may leave FusedLocationProviderClient in a transient state.
    setState(() => _isWarmingUp = true);
    try {
      await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() => _isWarmingUp = false);

    await _getCurrentLocation();
    _startPositionStream();
  }

  Future<bool> _checkAndRequestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _error = 'Please enable location services';
        _isLoadingLocation = false;
      });
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      setState(() {
        _error = 'Location permission denied';
        _isLoadingLocation = false;
      });
      return false;
    }
    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _error =
            'Location permission permanently denied. Please enable in settings.';
        _isLoadingLocation = false;
      });
      return false;
    }
    return true;
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _isLoadingLocation = false;
      });
      _mapController.move(_currentLocation!, _defaultZoom);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _currentLocation = _defaultCenter;
        _isLoadingLocation = false;
      });
    }
  }

  void _startPositionStream() {
    // Use distanceFilter: 0 so the first position fires immediately.
    // With distanceFilter: 2 the stream could stay silent while the user is
    // stationary, leaving _lastStreamPosition null when they tap Add Point.
    const settings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 0,
    );
    _positionStream = Geolocator.getPositionStream(
      locationSettings: settings,
    ).listen(_onPositionUpdate, onError: (_) {});
  }

  void _onPositionUpdate(Position position) {
    final newPos = LatLng(position.latitude, position.longitude);
    final accuracy = position.accuracy;
    _lastStreamPosition = position;

    setState(() {
      _currentAccuracy = accuracy;
      _currentLocation = newPos;
    });

    if (_followUser) {
      _mapController.move(newPos, _mapController.camera.zoom);
    }
  }

  // ── capture ───────────────────────────────────────────────────────────────

  Future<void> _capturePoint() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _isCapturing = true;
      _error = null;
    });

    try {
      // 1) Prefer the live stream position when available and accurate.
      //    Calling getCurrentPosition while a position stream is active can
      //    fail on the first attempt on Android 16 due to a provider conflict.
      if (_lastStreamPosition != null &&
          _currentAccuracy > 0 &&
          _currentAccuracy < 30) {
        _addCapturedPoint(
          _lastStreamPosition!.latitude,
          _lastStreamPosition!.longitude,
        );
        return;
      }

      // 2) Use the position already shown on the map (set by _getCurrentLocation
      //    or a stream update).  If the stream hasn't fired yet because the
      //    user is stationary, _currentLocation is still the valid position
      //    from init and is what the user sees on screen.
      if (_currentLocation != null && _currentLocation != _defaultCenter) {
        _addCapturedPoint(
          _currentLocation!.latitude,
          _currentLocation!.longitude,
        );
        return;
      }

      // 3) Explicit position request — only reached when both stream and init
      //    failed to deliver a real position (very rare).
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 15),
        ),
      );
      _addCapturedPoint(position.latitude, position.longitude);
    } catch (e) {
      // 4) Last resort: OS-cached last known position.
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          _addCapturedPoint(lastKnown.latitude, lastKnown.longitude);
          return;
        }
      } catch (_) {}
      setState(() => _error = 'Failed to capture point');
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  void _addCapturedPoint(double latitude, double longitude) {
    final nearby = widget.onReview != null && _points.any((point) =>
        Geolocator.distanceBetween(latitude, longitude, point.latitude, point.longitude) < 3);
    final newPoint = BoundaryPoint(
      latitude: latitude,
      longitude: longitude,
      order: _points.length,
    );
    setState(() {
      _points.add(newPoint);
      _proximityWarning = nearby
          ? 'This point is within 3 metres of another point. Check for an accidental repeat.'
          : null;
      _currentLocation = LatLng(latitude, longitude);
    });
    _mapController.move(_currentLocation!, _mapController.camera.zoom);
  }

  void _undoLastPoint() {
    if (_points.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() { _points.removeLast(); _proximityWarning = null; });
  }

  bool get _isValid => _points.length >= 3;

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (widget.showHeader) _buildHeader(),
        Expanded(child: _buildMapSection()),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.map, color: AppTheme.primary),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Mark Farm Boundary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            style: IconButton.styleFrom(backgroundColor: Colors.grey.shade100),
          ),
        ],
      ),
    );
  }

  Widget _buildMapSection() {
    if (_isLoadingLocation) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              _isWarmingUp
                  ? 'Warming up GPS for better accuracy...'
                  : 'Getting your location...',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    if (_error != null && _currentLocation == null) {
      return _buildPermissionError();
    }

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: Stack(
        children: [_buildMap(), _buildFloatingHint(), _buildToolbar()],
      ),
    );
  }

  // ── map ───────────────────────────────────────────────────────────────────

  Widget _buildMap() {
    final tileCache = MapTileCacheService.instance;

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _currentLocation ?? _defaultCenter,
        initialZoom: _defaultZoom,
        minZoom: 5,
        maxZoom: 20,
        onPositionChanged: (camera, hasGesture) =>
            setState(() => _followUser = false),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.copramis.profiling_tool',
          tileProvider: tileCache.isInitialized
              ? tileCache.getTileProvider()
              : NetworkTileProvider(),
        ),
        // Boundary lines
        if (_points.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: _points.map((p) => p.toLatLng()).toList(),
                color: AppTheme.primary,
                strokeWidth: 3,
              ),
            ],
          ),
        // Boundary polygon
        if (_points.length >= 3)
          PolygonLayer(
            polygons: [
              Polygon(
                points: _points.map((p) => p.toLatLng()).toList(),
                color: AppTheme.primary.withValues(alpha: 0.15),
                borderColor: AppTheme.primary,
                borderStrokeWidth: 2,
              ),
            ],
          ),
        // Markers
        MarkerLayer(
          markers: [
            if (_currentLocation != null)
              Marker(
                point: _currentLocation!,
                width: 20,
                height: 20,
                child: _LocationDot(accuracy: _currentAccuracy),
              ),
            ..._points.map(
              (p) => Marker(
                point: p.toLatLng(),
                width: 140,
                height: 60,
                child: _NumberedMarker(
                  number: p.index,
                  latitude: p.latitude,
                  longitude: p.longitude,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── floating hint ─────────────────────────────────────────────────────────

  Widget _buildFloatingHint() {
    final String message;
    final String? sub;
    final IconData icon;
    final Color color;

    if (_error != null) {
      message = _error!;
      sub = null;
      icon = Icons.error_outline;
      color = Colors.red;
    } else if (_isCapturing) {
      message = 'Capturing your location...';
      sub = null;
      icon = Icons.gps_fixed;
      color = Colors.blue;
    } else if (_proximityWarning != null && widget.onReview != null) {
      message = 'Points are very close';
      sub = _proximityWarning;
      icon = Icons.warning_amber_rounded;
      color = Colors.orange;
    } else if (_isValid) {
      message = widget.onReview == null ? 'Boundary captured!' : 'Ready for boundary review';
      sub = widget.onReview == null
          ? '${_points.length} points — tap Done to save'
          : '${_points.length} points — tap Review to check the boundary';
      icon = Icons.check_circle;
      color = Colors.green;
    } else if (_points.isEmpty) {
      message = 'Walk to the first corner point';
      sub = 'Then tap "Add Point" to mark it';
      icon = Icons.directions_walk;
      color = Colors.orange;
    } else {
      message = 'Walk to point ${_points.length + 1}';
      sub =
          'Need ${3 - _points.length > 0 ? 3 - _points.length : 0} more point(s) for a valid boundary';
      icon = Icons.add_location;
      color = Colors.blue;
    }

    return Positioned(
      top: 12,
      left: 16,
      right: 16,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: Container(
          key: ValueKey(message),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800,
                      ),
                    ),
                    if (sub != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                    if (widget.onReview != null) ...[
                      const SizedBox(height: 2),
                      Text(_currentAccuracy > 0
                          ? 'GPS accuracy: ±${_currentAccuracy.toStringAsFixed(1)} m'
                          : 'GPS accuracy unavailable',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── toolbar ───────────────────────────────────────────────────────────────

  Widget _buildToolbar() {
    return Positioned(
      bottom: 20,
      left: 16,
      right: 16,
      child: Column(
        children: [
          // Re-centre button
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FloatingActionButton.small(
                heroTag: 'recenter',
                onPressed: () {
                  if (_currentLocation != null) {
                    _mapController.move(_currentLocation!, _defaultZoom);
                    setState(() => _followUser = true);
                  }
                },
                backgroundColor: Colors.white,
                child: const Icon(Icons.my_location, color: AppTheme.primary),
              ),
            ),
          ),
          // Add Point button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: (_isCapturing || _isLoadingLocation)
                  ? null
                  : _capturePoint,
              icon: _isCapturing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.add_location_alt, size: 24),
              label: Text(
                _isCapturing ? 'Capturing...' : 'Add Point',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppTheme.primary.withValues(
                  alpha: 0.6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Counter / Undo / Done row
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // Point counter
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _isValid
                        ? Colors.green.withValues(alpha: 0.1)
                        : AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isValid
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 16,
                        color: _isValid ? Colors.green : AppTheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_points.length} point${_points.length != 1 ? 's' : ''}',
                        style: TextStyle(
                          color: _isValid ? Colors.green : AppTheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Undo
                TextButton.icon(
                  onPressed: _points.isEmpty ? null : _undoLastPoint,
                  icon: const Icon(Icons.undo, size: 20),
                  label: const Text('Undo'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey.shade700,
                    disabledForegroundColor: Colors.grey.shade400,
                  ),
                ),
                const SizedBox(width: 12),
                // Done
                FilledButton(
                  onPressed: _isValid && !_reviewing ? _saveBoundary : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.green,
                    disabledBackgroundColor: Colors.grey.shade300,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    widget.onReview == null ? 'Done' : 'Review',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveBoundary() async {
    var points = List<BoundaryPoint>.of(_points);
    if (widget.onReview != null) {
      final distinct = points.map((p) => '${p.latitude},${p.longitude}').toSet();
      if (distinct.length < 3) {
        setState(() => _error = 'Capture at least three distinct corners before review.');
        return;
      }
      setState(() { _reviewing = true; _error = null; });
      try {
        final reviewed = await widget.onReview!(points);
        if (!mounted || reviewed == null) return;
        points = reviewed;
      } finally {
        if (mounted) setState(() => _reviewing = false);
      }
    }
    if (!mounted) return;
    widget.onSaved?.call(points);
    if (widget.closeOnSave) Navigator.of(context).pop(points);
  }

  // ── permission error ──────────────────────────────────────────────────────

  Widget _buildPermissionError() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.location_off,
              size: 48,
              color: Colors.red.shade400,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Location Access Required',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => Geolocator.openAppSettings(),
                icon: const Icon(Icons.settings, size: 18),
                label: const Text('Open Settings'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Numbered marker with coordinate label
// ---------------------------------------------------------------------------

class _NumberedMarker extends StatefulWidget {
  final int number;
  final double latitude;
  final double longitude;

  const _NumberedMarker({
    required this.number,
    required this.latitude,
    required this.longitude,
  });

  @override
  State<_NumberedMarker> createState() => _NumberedMarkerState();
}

class _NumberedMarkerState extends State<_NumberedMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Coordinate label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Text(
              '${widget.latitude.toStringAsFixed(6)}, ${widget.longitude.toStringAsFixed(6)}',
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          // Numbered circle
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.4),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Text(
                '${widget.number}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Current location dot
// ---------------------------------------------------------------------------

class _LocationDot extends StatelessWidget {
  final double accuracy;

  const _LocationDot({required this.accuracy});

  @override
  Widget build(BuildContext context) {
    final color = accuracy < 10
        ? Colors.green
        : accuracy < 20
        ? Colors.blue
        : Colors.orange;

    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 4,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

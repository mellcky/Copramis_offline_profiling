import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/georoot/domain/georoot_boundary_models.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/georoot/review/georoot_editor_review.dart';
import 'package:copramis_tool/app/features/grower_registration/views/widgets/farm_boundary_card.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/document_upload_field.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';
import 'package:flutter/material.dart';

class FarmBoundaryCaptureValue {
  const FarmBoundaryCaptureValue({
    required this.points,
    this.method,
    this.surveyDocument,
  });

  final List<BoundaryPoint> points;
  final String? method;
  final FileUploadResult? surveyDocument;
}

class FarmBoundaryCaptureField extends StatelessWidget {
  const FarmBoundaryCaptureField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final FarmBoundaryCaptureValue value;
  final ValueChanged<FarmBoundaryCaptureValue> onChanged;

  Future<void> _open(BuildContext context) async {
    final updated = await showCustomBottomSheet<FarmBoundaryCaptureValue>(
      context: context,
      fixedHeight: MediaQuery.sizeOf(context).height * .9,
      child: _FarmBoundarySheet(value: value),
    );
    if (updated != null) onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final captured = value.points.isNotEmpty;
    final manual = value.method == 'MANUAL_ENTRY';
    return InkWell(
      onTap: () => _open(context),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(Icons.map_outlined, color: AppTheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Farm boundary',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    captured
                        ? '${value.points.length} corners captured${manual ? ' manually' : ' with GPS'}'
                        : 'Capture with GPS or enter corners manually',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _FarmBoundarySheet extends StatefulWidget {
  const _FarmBoundarySheet({required this.value});
  final FarmBoundaryCaptureValue value;

  @override
  State<_FarmBoundarySheet> createState() => _FarmBoundarySheetState();
}

class _FarmBoundarySheetState extends State<_FarmBoundarySheet> {
  late List<BoundaryPoint> _gpsPoints;
  late List<BoundaryPoint> _manualPoints;
  late String _method;
  FileUploadResult? _surveyDocument;
  String? _error;

  @override
  void initState() {
    super.initState();
    _method = widget.value.method ?? 'GPS_TRACE';
    _gpsPoints = _method == 'GPS_TRACE' ? [...widget.value.points] : [];
    _manualPoints = _method == 'MANUAL_ENTRY' ? [...widget.value.points] : [];
    _surveyDocument = widget.value.surveyDocument;
  }

  Future<void> _save() async {
    if (_method == 'MANUAL_ENTRY' && _manualPoints.length < 3) {
      setState(() => _error = 'Enter at least three boundary corners.');
      return;
    }
    if (_method == 'MANUAL_ENTRY' && _surveyDocument == null) {
      setState(() => _error = 'Attach a survey plan or supporting document.');
      return;
    }
    if (_manualPoints.map((p) => '${p.latitude},${p.longitude}').toSet().length < 3) {
      setState(() => _error = 'Enter at least three distinct corners before review.');
      return;
    }
    final reviewed = await _reviewGeoRootBoundary(_manualPoints);
    if (!mounted || reviewed == null) return;
    Navigator.pop(
      context,
      FarmBoundaryCaptureValue(
        points: reviewed.points,
        method: 'MANUAL_ENTRY',
        surveyDocument: _method == 'MANUAL_ENTRY' ? _surveyDocument : null,
      ),
    );
  }

  void _addManualCorner() => setState(
    () => _manualPoints.add(const BoundaryPoint(latitude: 0, longitude: 0)),
  );

  Future<GeoRootBoundaryCaptureResult?> _reviewGeoRootBoundary(
    List<BoundaryPoint> points,
  ) => Navigator.of(context).push<GeoRootBoundaryCaptureResult>(
    MaterialPageRoute(
      builder: (_) => GeoRootEditorReviewPage(existingPoints: points),
    ),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Farm boundary',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose how to capture the farm corners.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: DefaultTabController(
              key: ValueKey(_method),
              length: 2,
              initialIndex: _method == 'MANUAL_ENTRY' ? 1 : 0,
              child: Column(
                children: [
                  TabBar(
                    labelColor: AppTheme.primary,
                    unselectedLabelColor: Colors.grey.shade600,
                    indicatorColor: AppTheme.primary,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                    onTap: (index) => setState(() {
                      _method = index == 0 ? 'GPS_TRACE' : 'MANUAL_ENTRY';
                      _error = null;
                    }),
                    tabs: const [
                      Tab(
                        icon: Icon(Icons.my_location_outlined),
                        text: 'Capture coordinates',
                      ),
                      Tab(
                        icon: Icon(Icons.edit_location_alt_outlined),
                        text: 'Enter manually',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: TabBarView(
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        BoundaryMapCaptureSheet(
                                existingPoints: _gpsPoints,
                                showHeader: false,
                                closeOnSave: false,
                                onReview: (points) async =>
                                    (await _reviewGeoRootBoundary(points))?.points,
                                onSaved: (points) => Navigator.pop(
                                  context,
                                  FarmBoundaryCaptureValue(
                                    points: points,
                                    method: 'GPS_TRACE',
                                  ),
                                ),
                              ),
                        _ManualContent(
                          points: _manualPoints,
                          document: _surveyDocument,
                          onPointsChanged: (points) => setState(() {
                            _manualPoints = points;
                            _error = null;
                          }),
                          onDocumentChanged: (document) => setState(() {
                            _surveyDocument = document;
                            _error = null;
                          }),
                          onAdd: _addManualCorner,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_method == 'MANUAL_ENTRY' && _error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          if (_method == 'MANUAL_ENTRY') ...[
            const SizedBox(height: 12),
            SharedButton(onPressed: _save, label: const Text('Review boundary')),
          ],
        ],
      ),
    ),
  );
}

class _ManualContent extends StatelessWidget {
  const _ManualContent({
    required this.points,
    required this.document,
    required this.onPointsChanged,
    required this.onDocumentChanged,
    required this.onAdd,
  });
  final List<BoundaryPoint> points;
  final FileUploadResult? document;
  final ValueChanged<List<BoundaryPoint>> onPointsChanged;
  final ValueChanged<FileUploadResult?> onDocumentChanged;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      const Text(
        'Enter each farm corner in decimal degrees. A manual boundary must include supporting evidence.',
      ),
      const SizedBox(height: 16),
      for (var index = 0; index < points.length; index++)
        _CornerRow(
          index: index,
          point: points[index],
          canRemove: points.length > 3,
          onChanged: (point) {
            final updated = [...points]..[index] = point;
            onPointsChanged(updated);
          },
          onRemove: () {
            final updated = [...points]..removeAt(index);
            onPointsChanged(updated);
          },
        ),
      TextButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add),
        label: const Text('Add another corner'),
      ),
      const SizedBox(height: 12),
      DocumentUploadField(
        labelText: 'Survey plan or supporting document',
        helpText: 'Attach evidence for the manually entered or edited corners.',
        required: true,
        initialFile: document,
        onFileChanged: onDocumentChanged,
      ),
    ],
  );
}

class _CornerRow extends StatefulWidget {
  const _CornerRow({
    required this.index,
    required this.point,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
  });
  final int index;
  final BoundaryPoint point;
  final bool canRemove;
  final ValueChanged<BoundaryPoint> onChanged;
  final VoidCallback onRemove;
  @override
  State<_CornerRow> createState() => _CornerRowState();
}

class _CornerRowState extends State<_CornerRow> {
  late final TextEditingController _latitude = TextEditingController(
    text: widget.point.latitude == 0 ? '' : '${widget.point.latitude}',
  );
  late final TextEditingController _longitude = TextEditingController(
    text: widget.point.longitude == 0 ? '' : '${widget.point.longitude}',
  );
  void _changed() => widget.onChanged(
    BoundaryPoint(
      latitude: double.tryParse(_latitude.text) ?? 0,
      longitude: double.tryParse(_longitude.text) ?? 0,
    ),
  );
  @override
  void dispose() {
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: CustomTextField(
            controller: _latitude,
            labelText: 'Corner ${widget.index + 1} latitude',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _changed(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: CustomTextField(
            controller: _longitude,
            labelText: 'Longitude',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _changed(),
          ),
        ),
        if (widget.canRemove)
          IconButton(
            onPressed: widget.onRemove,
            icon: const Icon(Icons.remove_circle_outline),
          ),
      ],
    ),
  );
}

import 'package:material_ui/material_ui.dart';

import 'stock_field_decoration.dart';

class StockGrowerSelection {
  const StockGrowerSelection({
    required this.growerId,
    required this.farmId,
    required this.cropId,
    this.traceCode,
    this.traceabilityMasterId,
    this.geoLocation,
  });
  final String growerId;
  final String farmId;
  final String cropId;
  final String? traceCode;
  final String? traceabilityMasterId;
  final String? geoLocation;
}

class StockGrowerSelector extends StatefulWidget {
  const StockGrowerSelector({
    super.key,
    required this.growers,
    required this.onChanged,
    this.selection,
  });
  final List<Map<String, dynamic>> growers;
  final ValueChanged<StockGrowerSelection?> onChanged;
  final StockGrowerSelection? selection;

  @override
  State<StockGrowerSelector> createState() => _StockGrowerSelectorState();
}

class _StockGrowerSelectorState extends State<StockGrowerSelector> {
  String? _growerId;
  String? _farmId;
  String? _cropId;

  @override
  void initState() {
    super.initState();
    _applySelection(widget.selection);
  }

  @override
  void didUpdateWidget(covariant StockGrowerSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selection != oldWidget.selection) {
      _applySelection(widget.selection);
    }
  }

  void _applySelection(StockGrowerSelection? value) {
    _growerId = value?.growerId;
    _farmId = value?.farmId;
    _cropId = value?.cropId;
  }

  @override
  Widget build(BuildContext context) {
    final grower = _byId(widget.growers, _growerId, const ['id']);
    final farms = _maps(grower?['farm']);
    final farm = _byId(farms, _farmId, const ['farmId', 'id']);
    final crops = _maps(farm?['crops']);
    return Column(
      children: [
        _dropdown(
          context: context,
          label: 'Grower',
          value: _growerId,
          items: widget.growers,
          itemId: (item) => _id(item, const ['id']),
          itemLabel: _growerLabel,
          onChanged: (value) => setState(() {
            _growerId = value;
            _farmId = null;
            _cropId = null;
            widget.onChanged(null);
          }),
        ),
        const SizedBox(height: 12),
        _dropdown(
          context: context,
          label: 'Farm',
          value: _farmId,
          items: farms,
          itemId: (item) => _id(item, const ['farmId', 'id']),
          itemLabel: (farm) => _farmLabel(farm, farms.indexOf(farm)),
          enabled: grower != null,
          onChanged: (value) => setState(() {
            _farmId = value;
            _cropId = null;
            widget.onChanged(null);
          }),
        ),
        const SizedBox(height: 12),
        _dropdown(
          context: context,
          label: 'Crop',
          value: _cropId,
          items: crops,
          itemId: (item) => _id(item, const ['cropId', 'id']),
          itemLabel: (crop) => crop['cropName']?.toString() ?? 'Unnamed crop',
          enabled: farm != null,
          onChanged: (value) => setState(() {
            _cropId = value;
            widget.onChanged(_selection(grower, farm, crops));
          }),
        ),
      ],
    );
  }

  Widget _dropdown({
    required BuildContext context,
    required String label,
    required String? value,
    required List<Map<String, dynamic>> items,
    required String? Function(Map<String, dynamic>) itemId,
    required String Function(Map<String, dynamic>) itemLabel,
    required ValueChanged<String?> onChanged,
    bool enabled = true,
  }) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: stockFieldDecoration(context, label),
    items: items
        .map((item) => (item, itemId(item)))
        .where((entry) => entry.$2 != null)
        .map(
          (entry) => DropdownMenuItem(
            value: entry.$2,
            child: Text(itemLabel(entry.$1)),
          ),
        )
        .toList(),
    onChanged: enabled ? onChanged : null,
    validator: (current) => current == null ? 'Select a $label' : null,
  );

  StockGrowerSelection? _selection(
    Map<String, dynamic>? grower,
    Map<String, dynamic>? farm,
    List<Map<String, dynamic>> crops,
  ) {
    final crop = _byId(crops, _cropId, const ['cropId', 'id']);
    if (grower == null || farm == null || crop == null) return null;
    final growerId = _id(grower, const ['id']);
    final farmId = _id(farm, const ['farmId', 'id']);
    final cropId = _id(crop, const ['cropId', 'id']);
    if (growerId == null || farmId == null || cropId == null) return null;
    return StockGrowerSelection(
      growerId: growerId,
      farmId: farmId,
      cropId: cropId,
      traceCode: crop['traceCode']?.toString(),
      traceabilityMasterId: crop['traceabilityMasterId']?.toString(),
      geoLocation: _farmPlace(farm),
    );
  }

  Map<String, dynamic>? _byId(
    List<Map<String, dynamic>> items,
    String? id,
    List<String> keys,
  ) {
    if (id == null) return null;
    for (final item in items) {
      if (_id(item, keys) == id) return item;
    }
    return null;
  }

  String? _id(Map<String, dynamic> item, List<String> keys) {
    for (final key in keys) {
      final value = item[key]?.toString();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  List<Map<String, dynamic>> _maps(Object? value) => value is List
      ? value.whereType<Map>().map(Map<String, dynamic>.from).toList()
      : const [];

  String _growerLabel(Map<String, dynamic> grower) {
    final name = grower['growerName']?.toString() ?? 'Unnamed grower';
    final certificate = grower['certificateId']?.toString();
    return certificate == null || certificate.isEmpty
        ? name
        : '$name - $certificate';
  }

  String _farmLabel(Map<String, dynamic> farm, int index) {
    final place = _farmPlace(farm);
    final size = farm['totalFarmSize'];
    final unit = farm['sizeUnit'];
    final sizeLabel = size == null
        ? ''
        : ' - $size${unit == null ? '' : ' $unit'}';
    return 'Farm ${index + 1}${place == null ? '' : ' - $place'}$sizeLabel';
  }

  String? _farmPlace(Map<String, dynamic> farm) {
    final location = farm['location'] as Map?;
    final village = (location?['village'] as Map?)?['name']?.toString();
    final ward = (location?['ward'] as Map?)?['name']?.toString();
    final place = [
      village,
      ward,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(', ');
    return place.isEmpty ? null : place;
  }
}

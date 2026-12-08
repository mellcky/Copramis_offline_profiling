import 'package:copramis_tool/app/features/certification_offline_v2/models/warehouse_draft.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/reference_option.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/step_layout.dart';
import 'package:copramis_tool/app/features/grower_registration/views/widgets/location_capture_widget.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/shared/widgets/forms/standard_dropdown_menu.dart';
import 'package:material_ui/material_ui.dart';

/// Captures `WarehousePatch.rows` with the same reusable controls as farms.
class WarehouseStep extends StatefulWidget {
  const WarehouseStep({
    super.key,
    required this.wards,
    required this.villages,
    required this.activities,
    required this.warehouses,
    required this.onChanged,
    this.showErrors = false,
    this.validationTrigger = 0,
  });

  final List<RegistrationReferenceOption> wards;
  final List<RegistrationReferenceOption> villages;
  final List<RegistrationReferenceOption> activities;
  final List<WarehouseDraft> warehouses;
  final ValueChanged<List<WarehouseDraft>> onChanged;
  final bool showErrors;
  final int validationTrigger;

  @override
  State<WarehouseStep> createState() => _WarehouseStepState();
}

class _WarehouseStepState extends State<WarehouseStep>
    with AutomaticKeepAliveClientMixin {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _capacity = TextEditingController();
  String? _wardId;
  String? _villageId;
  String? _ownershipType;
  String? _activityId;
  bool _registeredWithOtherAuthority = false;
  double? _latitude;
  double? _longitude;
  bool _showErrors = false;
  int _warehouseValidationTrigger = 0;

  bool get _shouldShowErrors => _showErrors || widget.showErrors;
  int get _validationTrigger =>
      widget.validationTrigger + _warehouseValidationTrigger;

  List<RegistrationReferenceOption> get _villagesForWard => widget.villages
      .where((village) => village.wardId == null || village.wardId == _wardId)
      .toList();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _capacity.dispose();
    super.dispose();
  }

  void _addWarehouse() {
    final capacity = double.tryParse(_capacity.text.trim());
    final invalid =
        _name.text.trim().isEmpty ||
        _address.text.trim().isEmpty ||
        _wardId == null ||
        _villageId == null ||
        _latitude == null ||
        _longitude == null ||
        capacity == null ||
        capacity <= 0 ||
        _ownershipType == null ||
        _activityId == null;
    if (invalid) {
      setState(() {
        _showErrors = true;
        _warehouseValidationTrigger++;
      });
      return;
    }

    final village = _villagesForWard.where((item) => item.id == _villageId);
    final location = village.isEmpty
        ? const <String, dynamic>{}
        : village.first.data;
    final selectedWards = widget.wards.where((ward) => ward.id == _wardId);
    final snapshot = village.isEmpty
        ? (selectedWards.isEmpty
              ? 'Warehouse location'
              : selectedWards.first.label)
        : village.first.label;
    widget.onChanged([
      ...widget.warehouses,
      WarehouseDraft(
        warehouseName: _name.text.trim(),
        physicalAddress: _address.text.trim(),
        wardId: _wardId!,
        locationSnapshot: snapshot,
        latitude: _latitude!,
        longitude: _longitude!,
        capacityMt: capacity,
        ownershipType: _ownershipType!,
        warehouseDomainActivityId: _activityId!,
        registeredWithOtherAuthority: _registeredWithOtherAuthority,
        regionId: location['regionId']?.toString(),
        districtId: location['districtId']?.toString(),
      ),
    ]);
    _reset();
  }

  void _reset() => setState(() {
    _name.clear();
    _address.clear();
    _capacity.clear();
    _wardId = null;
    _villageId = null;
    _ownershipType = null;
    _activityId = null;
    _registeredWithOtherAuthority = false;
    _latitude = null;
    _longitude = null;
    _showErrors = false;
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RegistrationStepBody(
      title: 'Warehouse details',
      subtitle:
          'Add every warehouse for this owner. Each warehouse must be in a ward assigned to your operation.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...widget.warehouses.asMap().entries.map(
            (entry) => _WarehouseSummary(
              index: entry.key,
              warehouse: entry.value,
              wardLabel: _labelFor(widget.wards, entry.value.wardId),
              activityLabel: _labelFor(
                widget.activities,
                entry.value.warehouseDomainActivityId,
              ),
              onRemove: () => widget.onChanged([
                ...widget.warehouses.where((item) => item != entry.value),
              ]),
            ),
          ),
          if (widget.warehouses.isNotEmpty) const SizedBox(height: 20),
          CustomTextField(
            controller: _name,
            labelText: 'Warehouse name',
            validator: _required('Warehouse name'),
            validationTrigger: _validationTrigger,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _address,
            labelText: 'Warehouse physical address',
            maxLines: 2,
            validator: _required('Warehouse physical address'),
            validationTrigger: _validationTrigger,
          ),
          const SizedBox(height: 14),
          StandardDropdownMenu(
            key: ValueKey('warehouse_ward_$_wardId'),
            initialSelection: _wardId,
            label: 'Warehouse ward',
            hintText: 'Select ward',
            options: widget.wards
                .map(
                  (ward) => DropdownOption(value: ward.id, label: ward.label),
                )
                .toList(),
            onSelected: (value) => setState(() {
              _wardId = value;
              _villageId = null;
            }),
            errorText: _shouldShowErrors && _wardId == null
                ? 'Select the warehouse ward.'
                : null,
          ),
          const SizedBox(height: 14),
          StandardDropdownMenu(
            key: ValueKey('warehouse_village_${_wardId}_$_villageId'),
            initialSelection: _villageId,
            label: 'Warehouse village',
            hintText: 'Select village',
            enabled: _wardId != null,
            options: _villagesForWard
                .map(
                  (village) =>
                      DropdownOption(value: village.id, label: village.label),
                )
                .toList(),
            onSelected: (value) => setState(() => _villageId = value),
            errorText: _shouldShowErrors && _villageId == null
                ? 'Select the warehouse village.'
                : null,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _capacity,
            labelText: 'Storage capacity (MT)',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (value) {
              final capacity = double.tryParse(value?.trim() ?? '');
              return capacity == null || capacity <= 0
                  ? 'Enter a capacity greater than zero.'
                  : null;
            },
            validationTrigger: _validationTrigger,
          ),
          const SizedBox(height: 14),
          StandardDropdownMenu(
            key: ValueKey('warehouse_ownership_$_ownershipType'),
            initialSelection: _ownershipType,
            label: 'Ownership',
            hintText: 'Select ownership',
            options: const [
              DropdownOption(value: 'PRIVATE', label: 'Private'),
              DropdownOption(value: 'GOVERNMENT', label: 'Government'),
            ],
            onSelected: (value) => setState(() => _ownershipType = value),
            errorText: _shouldShowErrors && _ownershipType == null
                ? 'Select the warehouse ownership.'
                : null,
          ),
          const SizedBox(height: 14),
          StandardDropdownMenu(
            key: ValueKey('warehouse_activity_$_activityId'),
            initialSelection: _activityId,
            label: 'Warehouse activity',
            hintText: 'Select activity',
            options: widget.activities
                .map(
                  (activity) =>
                      DropdownOption(value: activity.id, label: activity.label),
                )
                .toList(),
            onSelected: (value) => setState(() => _activityId = value),
            errorText: _shouldShowErrors && _activityId == null
                ? 'Select the warehouse activity.'
                : null,
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Registered with another authority'),
            value: _registeredWithOtherAuthority,
            onChanged: (value) =>
                setState(() => _registeredWithOtherAuthority = value),
          ),
          const SizedBox(height: 8),
          LocationCaptureWidget(
            label: 'Warehouse GPS location',
            onLocationCaptured: (latitude, longitude) => setState(() {
              _latitude = latitude;
              _longitude = longitude;
            }),
          ),
          if (_shouldShowErrors && (_latitude == null || _longitude == null))
            const Padding(
              padding: EdgeInsets.only(top: 6, left: 16),
              child: Text(
                'Capture the warehouse GPS location.',
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          const SizedBox(height: 18),
          SharedButton(
            leadingIcon: const Icon(Icons.add),
            label: Text(
              widget.warehouses.isEmpty
                  ? 'Add warehouse'
                  : 'Add another warehouse',
            ),
            onPressed: _addWarehouse,
            type: ButtonType.outlined,
            borderColor: Theme.of(context).colorScheme.primary,
            height: 52,
          ),
          if (_shouldShowErrors && widget.warehouses.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Add at least one complete warehouse.',
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  String? Function(String?) _required(String label) =>
      (value) =>
          value == null || value.trim().isEmpty ? '$label is required.' : null;

  String _labelFor(List<RegistrationReferenceOption> options, String id) {
    for (final option in options) {
      if (option.id == id) return option.label;
    }
    return id;
  }
}

class _WarehouseSummary extends StatelessWidget {
  const _WarehouseSummary({
    required this.index,
    required this.warehouse,
    required this.wardLabel,
    required this.activityLabel,
    required this.onRemove,
  });

  final int index;
  final WarehouseDraft warehouse;
  final String wardLabel;
  final String activityLabel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      leading: const Icon(Icons.warehouse_outlined),
      title: Text('Warehouse ${index + 1}: ${warehouse.warehouseName}'),
      subtitle: Text(
        '${warehouse.capacityMt} MT · ${warehouse.locationSnapshot}',
      ),
      trailing: IconButton(
        tooltip: 'Remove warehouse ${index + 1}',
        icon: const Icon(Icons.delete_outline),
        onPressed: onRemove,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        _detail('Physical address', warehouse.physicalAddress),
        _detail('Ward', wardLabel),
        _detail('Village / location', warehouse.locationSnapshot),
        _detail(
          'GPS coordinates',
          '${warehouse.latitude.toStringAsFixed(6)}, ${warehouse.longitude.toStringAsFixed(6)}',
        ),
        _detail('Capacity', '${warehouse.capacityMt} MT'),
        _detail(
          'Ownership',
          warehouse.ownershipType == 'GOVERNMENT' ? 'Government' : 'Private',
        ),
        _detail('Warehouse activity', activityLabel),
        _detail(
          'Registered with another authority',
          warehouse.registeredWithOtherAuthority ? 'Yes' : 'No',
        ),
      ],
    ),
  );

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 142,
          child: Text(label, style: const TextStyle(color: Colors.black54)),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

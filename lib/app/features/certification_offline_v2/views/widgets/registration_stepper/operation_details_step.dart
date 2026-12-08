import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/warehouse_draft.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/application_field_documents_section.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/local_amcos_picker.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/operation_dynamic_attribute_field.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/reference_option.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/step_layout.dart';
import 'package:copramis_tool/app/shared/widgets/forms/farmer_photo_capture_field.dart';
import 'package:material_ui/material_ui.dart';

class RegistrationOperationDetailsStep extends StatelessWidget {
  const RegistrationOperationDetailsStep({
    super.key,
    required this.operationName,
    required this.operationId,
    required this.amcos,
    required this.amcosId,
    required this.dynamicFields,
    required this.dynamicControllers,
    required this.documentFields,
    required this.documentFiles,
    required this.isProducer,
    required this.producerPhoto,
    required this.belongsToAmcos,
    this.warehouses = const [],
    this.wards = const [],
    this.warehouseActivities = const [],
    required this.onAmcosChanged,
    required this.onBelongsToAmcosChanged,
    required this.onDocumentsChanged,
    required this.onProducerPhotoChanged,
    this.showErrors = false,
    this.validationTrigger = 0,
  });
  final String operationName;
  final String operationId;
  final List<RegistrationReferenceOption> amcos;
  final String? amcosId;
  final List<RegistrationReferenceOption> dynamicFields;
  final Map<String, TextEditingController> dynamicControllers;
  final List<RegistrationReferenceOption> documentFields;
  final Map<String, FileUploadResult?> documentFiles;
  final bool isProducer;
  final FileUploadResult? producerPhoto;
  final bool belongsToAmcos;
  final List<WarehouseDraft> warehouses;
  final List<RegistrationReferenceOption> wards;
  final List<RegistrationReferenceOption> warehouseActivities;
  final ValueChanged<String?> onAmcosChanged;
  final ValueChanged<bool> onBelongsToAmcosChanged;
  final ValueChanged<Map<String, FileUploadResult?>> onDocumentsChanged;
  final ValueChanged<FileUploadResult?> onProducerPhotoChanged;
  final bool showErrors;
  final int validationTrigger;

  @override
  Widget build(BuildContext context) => RegistrationStepBody(
    title: 'Operation details',
    subtitle: 'Complete the fields configured for $operationName.',
    child: Column(
      children: [
        if (isProducer && amcos.isNotEmpty) ...[
          BinaryRegistrationChoice(
            value: belongsToAmcos,
            yes: 'This producer belongs to an AMCOS',
            no: 'Leave unchecked when the producer is not an AMCOS member.',
            onChanged: onBelongsToAmcosChanged,
          ),
          const SizedBox(height: 14),
          if (belongsToAmcos) ...[
            LocalAmcosPicker(
              operationId: operationId,
              options: amcos,
              selectedId: amcosId,
              onSelected: onAmcosChanged,
              errorText: null,
            ),
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Optional: select the primary AMCOS when it is known.',
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
        if (isProducer) ...[
          FarmerPhotoCaptureField(
            labelText: 'Producer photo',
            helpText: 'Optional photo of the producer for this registration.',
            initialFile: producerPhoto,
            onFileChanged: onProducerPhotoChanged,
          ),
          const SizedBox(height: 20),
        ],
        if (!isProducer && warehouses.isNotEmpty) ...[
          _WarehouseReviewSection(
            warehouses: warehouses,
            wards: wards,
            activities: warehouseActivities,
          ),
          const SizedBox(height: 20),
        ],
        ...dynamicFields.expand(
          (field) => [
            OperationDynamicAttributeField(
              key: ValueKey(field.id),
              field: field,
              controller: dynamicControllers[field.id]!,
              showErrors: showErrors,
              validationTrigger: validationTrigger,
            ),
            const SizedBox(height: 14),
          ],
        ),
        ApplicationFieldDocumentsSection(
          fields: documentFields,
          files: documentFiles,
          onChanged: onDocumentsChanged,
          showErrors: showErrors,
        ),
        const SizedBox(height: 6),
        const RegistrationHelperText(
          'Use Back to review steps, then save this registration for sync.',
        ),
      ],
    ),
  );
}

class _WarehouseReviewSection extends StatelessWidget {
  const _WarehouseReviewSection({
    required this.warehouses,
    required this.wards,
    required this.activities,
  });

  final List<WarehouseDraft> warehouses;
  final List<RegistrationReferenceOption> wards;
  final List<RegistrationReferenceOption> activities;

  String _labelFor(List<RegistrationReferenceOption> options, String id) {
    for (final option in options) {
      if (option.id == id) return option.label;
    }
    return id;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Captured warehouses',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      for (var index = 0; index < warehouses.length; index++)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Warehouse ${index + 1}: ${warehouses[index].warehouseName}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                _row('Physical address', warehouses[index].physicalAddress),
                _row('Ward', _labelFor(wards, warehouses[index].wardId)),
                _row('Village / location', warehouses[index].locationSnapshot),
                _row(
                  'GPS coordinates',
                  '${warehouses[index].latitude.toStringAsFixed(6)}, ${warehouses[index].longitude.toStringAsFixed(6)}',
                ),
                _row('Capacity', '${warehouses[index].capacityMt} MT'),
                _row(
                  'Ownership',
                  warehouses[index].ownershipType == 'GOVERNMENT'
                      ? 'Government'
                      : 'Private',
                ),
                _row(
                  'Warehouse activity',
                  _labelFor(
                    activities,
                    warehouses[index].warehouseDomainActivityId,
                  ),
                ),
                _row(
                  'Registered with another authority',
                  warehouses[index].registeredWithOtherAuthority ? 'Yes' : 'No',
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 7),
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

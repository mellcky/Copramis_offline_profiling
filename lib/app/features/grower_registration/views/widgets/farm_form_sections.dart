/// Farm Form Sections Widget
/// Composed form sections for the grower farm form
library;

import 'package:material_ui/material_ui.dart';
import 'farm_size_fields.dart';
import 'land_info_fields.dart';
import 'farm_attachment_field.dart';
import 'crops_selection_field.dart';
import 'farm_boundary_card.dart';
import 'form_section_title.dart';

/// All farm form sections composed together
class FarmFormSections extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController totalFarmSizeController;
  final TextEditingController cultivatedAreaController;
  final String? selectedSizeUnit;
  final String? selectedLandOwnership;
  final String? selectedLandUse;
  final String? selectedSoilType;
  final String? selectedFarmingType;
  final bool soilTested;
  final String? attachmentFileName;
  final String? selectedAttachmentType;
  final List<Crop> selectedCrops;
  final List<BoundaryPoint> boundaryPoints;
  final ValueChanged<String?> onSizeUnitChanged;
  final ValueChanged<String?> onLandOwnershipChanged;
  final ValueChanged<String?> onLandUseChanged;
  final ValueChanged<String?> onSoilTypeChanged;
  final ValueChanged<String?> onFarmingTypeChanged;
  final ValueChanged<bool> onSoilTestedChanged;
  final ValueChanged<String?> onAttachmentTypeChanged;
  final ValueChanged<FarmAttachmentResult?> onFileChanged;
  final ValueChanged<List<Crop>> onCropsChanged;
  final ValueChanged<List<BoundaryPoint>> onBoundaryChanged;

  // Dropdown error texts (attachment section excluded)
  final String? sizeUnitError;
  final String? landOwnershipError;
  final String? landUseError;
  final String? soilTypeError;
  final String? farmingTypeError;
  final String? cropsError;
  final String? boundaryError;

  const FarmFormSections({
    required this.formKey,
    required this.totalFarmSizeController,
    required this.cultivatedAreaController,
    required this.selectedSizeUnit,
    required this.selectedLandOwnership,
    required this.selectedLandUse,
    required this.selectedSoilType,
    required this.selectedFarmingType,
    required this.soilTested,
    required this.attachmentFileName,
    required this.selectedAttachmentType,
    required this.selectedCrops,
    required this.boundaryPoints,
    required this.onSizeUnitChanged,
    required this.onLandOwnershipChanged,
    required this.onLandUseChanged,
    required this.onSoilTypeChanged,
    required this.onFarmingTypeChanged,
    required this.onSoilTestedChanged,
    required this.onAttachmentTypeChanged,
    required this.onFileChanged,
    required this.onCropsChanged,
    required this.onBoundaryChanged,
    this.sizeUnitError,
    this.landOwnershipError,
    this.landUseError,
    this.soilTypeError,
    this.farmingTypeError,
    this.cropsError,
    this.boundaryError,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionSpaced('Farm Size Information', _buildFarmSize()),
          _sectionSpaced('Land Information', _buildLandInfo()),
          _sectionSpaced('Farm Attachment', _buildAttachment()),
          _sectionSpaced('Crops', _buildCrops()),
          _sectionSpaced('Farm Boundary', _buildBoundary()),
        ],
      ),
    );
  }

  Widget _sectionSpaced(String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [FormSectionTitle(title), const SizedBox(height: 16), child],
      ),
    );
  }

  Widget _buildFarmSize() {
    return FarmSizeFields(
      totalFarmSizeController: totalFarmSizeController,
      cultivatedAreaController: cultivatedAreaController,
      selectedSizeUnit: selectedSizeUnit,
      onSizeUnitChanged: onSizeUnitChanged,
      sizeUnitError: sizeUnitError,
    );
  }

  Widget _buildLandInfo() {
    return LandInfoFields(
      selectedLandOwnership: selectedLandOwnership,
      selectedLandUse: selectedLandUse,
      selectedSoilType: selectedSoilType,
      selectedFarmingType: selectedFarmingType,
      soilTested: soilTested,
      onLandOwnershipChanged: onLandOwnershipChanged,
      onLandUseChanged: onLandUseChanged,
      onSoilTypeChanged: onSoilTypeChanged,
      onFarmingTypeChanged: onFarmingTypeChanged,
      onSoilTestedChanged: onSoilTestedChanged,
      landOwnershipError: landOwnershipError,
      landUseError: landUseError,
      soilTypeError: soilTypeError,
      farmingTypeError: farmingTypeError,
    );
  }

  Widget _buildAttachment() {
    return FarmAttachmentField(
      attachmentFileName: attachmentFileName,
      selectedAttachmentType: selectedAttachmentType,
      onAttachmentTypeChanged: onAttachmentTypeChanged,
      onFileChanged: onFileChanged,
    );
  }

  Widget _buildCrops() {
    return CropsSelectionField(
      selectedCrops: selectedCrops,
      onCropsChanged: onCropsChanged,
      errorText: cropsError,
    );
  }

  Widget _buildBoundary() {
    return FarmBoundaryCard(
      points: boundaryPoints,
      onBoundaryChanged: onBoundaryChanged,
      errorText: boundaryError,
    );
  }
}

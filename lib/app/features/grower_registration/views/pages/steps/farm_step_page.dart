import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/themes/app_theme.dart';
import '../../../../../shared/widgets/buttons/shared_button.dart';
import '../../widgets/farm_form_sections.dart';
import '../../widgets/location_selector_widget.dart';
import '../../widgets/form_section_title.dart';
import '../../widgets/crops_selection_field.dart';
import '../../widgets/farm_boundary_card.dart';
import '../../widgets/saved_farms_list.dart';
import '../../widgets/saved_farm_model.dart';
import 'package:copramis_tool/app/features/grower_registration/providers/grower_registration_provider.dart';

/// Farm step - Full farm form matching copramis_mobile
class FarmStepPage extends ConsumerStatefulWidget {
  final VoidCallback onContinue;
  final VoidCallback onBack;

  const FarmStepPage({
    super.key,
    required this.onContinue,
    required this.onBack,
  });

  @override
  ConsumerState<FarmStepPage> createState() => _FarmStepPageState();
}

class _FarmStepPageState extends ConsumerState<FarmStepPage> {
  final _formKey = GlobalKey<FormState>();
  final _totalFarmSizeCtrl = TextEditingController();
  final _cultivatedAreaCtrl = TextEditingController();

  // Form state
  String? _selectedSizeUnit;
  String? _selectedLandOwnership;
  String? _selectedLandUse;
  String? _selectedSoilType;
  String? _selectedFarmingType;
  bool _soilTested = false;
  String? _selectedAttachmentType;
  String? _attachmentFileName;
  String? _attachmentBase64;
  List<Crop> _selectedCrops = [];
  List<BoundaryPoint> _boundaryPoints = [];

  // Farm location state
  String? _farmWardId;
  String? _farmVillageId;

  // Dropdown error state (attachment section excluded)
  String? _farmWardError;
  String? _farmVillageError;
  String? _sizeUnitError;
  String? _landOwnershipError;
  String? _landUseError;
  String? _soilTypeError;
  String? _farmingTypeError;
  String? _cropsError;
  String? _boundaryError;

  // Editing state: null = adding new farm, int = editing existing farm
  int? _editingIndex;
  bool _isSavingFarm = false;

  // Key that increments on reset to force widget recreation
  int _formResetKey = 0;

  @override
  void initState() {
    super.initState();
    // In edit mode, pre-load the first farm into the form so data is visible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final editingId = ref
          .read(registrationSubmissionNotifierProvider)
          .editingId;
      if (editingId != null) {
        final farms = ref.read(savedFarmsProvider);
        if (farms.isNotEmpty && _editingIndex == null) {
          _editFarm(0);
        }
      }
    });
  }

  @override
  void dispose() {
    _totalFarmSizeCtrl.dispose();
    _cultivatedAreaCtrl.dispose();
    super.dispose();
  }

  void _resetForm() {
    _totalFarmSizeCtrl.clear();
    _cultivatedAreaCtrl.clear();
    setState(() {
      _selectedSizeUnit = null;
      _selectedLandOwnership = null;
      _selectedLandUse = null;
      _selectedSoilType = null;
      _selectedFarmingType = null;
      _soilTested = false;
      _selectedAttachmentType = null;
      _attachmentFileName = null;
      _attachmentBase64 = null;
      _selectedCrops = [];
      _boundaryPoints = [];
      _farmWardId = null;
      _farmVillageId = null;
      _editingIndex = null;
      // Clear all errors
      _farmWardError = null;
      _farmVillageError = null;
      _sizeUnitError = null;
      _landOwnershipError = null;
      _landUseError = null;
      _soilTypeError = null;
      _farmingTypeError = null;
      _cropsError = null;
      _boundaryError = null;
      _formResetKey++; // Force all child widgets to rebuild with fresh state
    });
  }

  void _saveFarm() {
    // Validate all text fields — will shake + show inline errors.
    final textFieldsValid = _formKey.currentState?.validate() ?? false;

    // Validate required dropdowns (attachment section is excluded).
    final wardError = _farmWardId == null ? 'Please select a farm ward' : null;
    final villageError = _farmVillageId == null
        ? 'Please select a farm village'
        : null;
    final sizeUnitError = _selectedSizeUnit == null
        ? 'Please select a size unit'
        : null;
    final landOwnershipError = _selectedLandOwnership == null
        ? 'Please select land ownership'
        : null;
    final landUseError = _selectedLandUse == null
        ? 'Please select current land use'
        : null;
    final soilTypeError = _selectedSoilType == null
        ? 'Please select soil type'
        : null;
    final farmingTypeError = _selectedFarmingType == null
        ? 'Please select farming type'
        : null;
    final cropsError = _selectedCrops.isEmpty
        ? 'Please select at least one crop'
        : null;
    final boundaryError = _boundaryPoints.length < 3
        ? 'Please capture at least 3 boundary points'
        : null;

    setState(() {
      _farmWardError = wardError;
      _farmVillageError = villageError;
      _sizeUnitError = sizeUnitError;
      _landOwnershipError = landOwnershipError;
      _landUseError = landUseError;
      _soilTypeError = soilTypeError;
      _farmingTypeError = farmingTypeError;
      _cropsError = cropsError;
      _boundaryError = boundaryError;
    });

    final dropdownsValid =
        wardError == null &&
        villageError == null &&
        sizeUnitError == null &&
        landOwnershipError == null &&
        landUseError == null &&
        soilTypeError == null &&
        farmingTypeError == null &&
        cropsError == null &&
        boundaryError == null;

    if (!textFieldsValid || !dropdownsValid) return;

    final totalSize = double.tryParse(_totalFarmSizeCtrl.text) ?? 0;
    final cultivated = double.tryParse(_cultivatedAreaCtrl.text) ?? 0;

    // Cross-field check: cultivated area must not exceed total farm size.
    if (cultivated > totalSize) {
      _showError('Cultivated area must not exceed total farm size');
      return;
    }
    // TODO: Re-enable crop validation when crops are fetched from API
    // if (_selectedCrops.isEmpty) {
    //   _showError('Please select at least one crop');
    //   return;
    // }

    setState(() => _isSavingFarm = true);

    final farm = SavedFarm(
      totalFarmSize: totalSize,
      sizeUnit: _selectedSizeUnit ?? 'ACRES',
      cultivatedArea: cultivated,
      landOwnership: _selectedLandOwnership ?? '',
      currentLandUse: _selectedLandUse ?? '',
      soilType: _selectedSoilType ?? '',
      farmingType: _selectedFarmingType ?? '',
      soilTested: _soilTested,
      attachmentFileName: _attachmentFileName,
      attachmentBase64: _attachmentBase64,
      attachmentType: _selectedAttachmentType,
      crops: _selectedCrops,
      boundary: _boundaryPoints,
      wardId: _farmWardId,
      villageId: _farmVillageId,
    );

    final notifier = ref.read(savedFarmsProvider.notifier);
    if (_editingIndex != null) {
      notifier.updateFarm(_editingIndex!, farm);
      _showSuccess('Farm updated');
    } else {
      notifier.addFarm(farm);
      _showSuccess('Farm added');
    }

    setState(() => _isSavingFarm = false);

    // Clear the form to allow entering another farm
    _resetForm();
  }

  void _editFarm(int index) {
    final farms = ref.read(savedFarmsProvider);
    if (index < 0 || index >= farms.length) return;
    final farm = farms[index];
    setState(() {
      _editingIndex = index;
      _totalFarmSizeCtrl.text = farm.totalFarmSize.toString();
      _cultivatedAreaCtrl.text = farm.cultivatedArea.toString();
      _selectedSizeUnit = farm.sizeUnit;
      _selectedLandOwnership = farm.landOwnership;
      _selectedLandUse = farm.currentLandUse;
      _selectedSoilType = farm.soilType;
      _selectedFarmingType = farm.farmingType;
      _soilTested = farm.soilTested;
      _selectedAttachmentType = farm.attachmentType;
      _attachmentFileName = farm.attachmentFileName;
      _attachmentBase64 = farm.attachmentBase64;
      _selectedCrops = List.from(farm.crops);
      _boundaryPoints = List.from(farm.boundary);
      _farmWardId = farm.wardId;
      _farmVillageId = farm.villageId;
      // Clear errors when loading an existing farm
      _farmWardError = null;
      _farmVillageError = null;
      _sizeUnitError = null;
      _landOwnershipError = null;
      _landUseError = null;
      _soilTypeError = null;
      _farmingTypeError = null;
      _cropsError = null;
      _boundaryError = null;
      // Force keyed child widgets (LocationSelector, FarmFormSections, etc.)
      // to rebuild via initState so they pick up the loaded values.
      _formResetKey++;
    });
  }

  void _deleteFarm(int index) {
    ref.read(savedFarmsProvider.notifier).deleteFarm(index);
    // If we were editing this farm, cancel the edit
    if (_editingIndex == index) {
      _resetForm();
    } else if (_editingIndex != null && _editingIndex! > index) {
      // Adjust editing index if a farm before it was deleted
      setState(() => _editingIndex = _editingIndex! - 1);
    }
    _showSuccess('Farm deleted');
  }

  void _proceedToNext() {
    final savedFarms = ref.read(savedFarmsProvider);
    if (savedFarms.isEmpty) {
      _showError('Please add at least one farm before continuing');
      return;
    }
    widget.onContinue();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildScrollContent()),
            _buildNavigationButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildScrollContent() => CustomScrollView(
    physics: const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    ),
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            // Farm Location Section
            const FormSectionTitle('Farm Location'),
            const SizedBox(height: 16),
            LocationSelector(
              key: ValueKey('loc_$_formResetKey'),
              selectedWardId: _farmWardId,
              selectedVillageId: _farmVillageId,
              onWardChanged: (wardId, wardName) {
                setState(() {
                  _farmWardId = wardId;
                  _farmWardError = null;
                });
              },
              onVillageChanged: (villageId, villageName) {
                setState(() {
                  _farmVillageId = villageId;
                  _farmVillageError = null;
                });
              },
              isRequired: true,
              wardLabel: 'Farm Ward',
              villageLabel: 'Farm Village',
              wardError: _farmWardError,
              villageError: _farmVillageError,
            ),
            const SizedBox(height: 24),
            // Rest of form sections
            FarmFormSections(
              key: ValueKey('form_$_formResetKey'),
              formKey: _formKey,
              totalFarmSizeController: _totalFarmSizeCtrl,
              cultivatedAreaController: _cultivatedAreaCtrl,
              selectedSizeUnit: _selectedSizeUnit,
              selectedLandOwnership: _selectedLandOwnership,
              selectedLandUse: _selectedLandUse,
              selectedSoilType: _selectedSoilType,
              selectedFarmingType: _selectedFarmingType,
              soilTested: _soilTested,
              attachmentFileName: _attachmentFileName,
              selectedAttachmentType: _selectedAttachmentType,
              selectedCrops: _selectedCrops,
              boundaryPoints: _boundaryPoints,
              onSoilTestedChanged: (v) => setState(() => _soilTested = v),
              onAttachmentTypeChanged: (v) =>
                  setState(() => _selectedAttachmentType = v),
              onFileChanged: (result) => setState(() {
                _attachmentFileName = result?.fileName;
                _attachmentBase64 = result?.base64Content;
              }),
              onCropsChanged: (crops) => setState(() {
                _selectedCrops = crops;
                if (crops.isNotEmpty) _cropsError = null;
              }),
              onBoundaryChanged: (pts) => setState(() {
                _boundaryPoints = pts;
                if (pts.length >= 3) _boundaryError = null;
              }),
              sizeUnitError: _sizeUnitError,
              landOwnershipError: _landOwnershipError,
              landUseError: _landUseError,
              soilTypeError: _soilTypeError,
              farmingTypeError: _farmingTypeError,
              cropsError: _cropsError,
              boundaryError: _boundaryError,
              onSizeUnitChanged: (v) => setState(() {
                _selectedSizeUnit = v;
                _sizeUnitError = null;
              }),
              onLandOwnershipChanged: (v) => setState(() {
                _selectedLandOwnership = v;
                _landOwnershipError = null;
              }),
              onLandUseChanged: (v) => setState(() {
                _selectedLandUse = v;
                _landUseError = null;
              }),
              onSoilTypeChanged: (v) => setState(() {
                _selectedSoilType = v;
                _soilTypeError = null;
              }),
              onFarmingTypeChanged: (v) => setState(() {
                _selectedFarmingType = v;
                _farmingTypeError = null;
              }),
            ),
            const SizedBox(height: 24),
            _buildAddFarmButton(),
            // Show saved farms from the provider
            Builder(
              builder: (context) {
                final savedFarms = ref.watch(savedFarmsProvider);
                if (savedFarms.isEmpty) return const SizedBox.shrink();
                return Column(
                  children: [
                    const SizedBox(height: 24),
                    SavedFarmsList(
                      farms: savedFarms,
                      onEdit: _editFarm,
                      onDelete: _deleteFarm,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
          ]),
        ),
      ),
    ],
  );

  Widget _buildAddFarmButton() => SharedButton(
    onPressed: _isSavingFarm ? null : _saveFarm,
    label: Text(
      _editingIndex != null ? 'Update Farm' : 'Add Farm',
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
    isLoading: _isSavingFarm,
    width: double.infinity,
    type: ButtonType.outlined,
    borderColor: AppTheme.primary,
    color: AppTheme.primary,
  );

  Widget _buildNavigationButtons() => Container(
    padding: const EdgeInsets.all(20),
    child: SharedButton(
      onPressed: _proceedToNext,
      label: const Text(
        'Continue',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      trailingIcon: const Icon(
        Icons.arrow_forward,
        color: Colors.white,
        size: 20,
      ),
    ),
  );
}

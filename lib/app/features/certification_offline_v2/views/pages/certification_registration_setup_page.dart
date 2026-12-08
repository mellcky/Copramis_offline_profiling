import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/core/utils/validators/certification_v2_phone.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/offline_operation.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/party_document_requirement.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/producer_farm_draft.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/warehouse_draft.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/providers/certification_v2_state.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_local_repository.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/account_step.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/certification_registration_success_dialog.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/operation_details_step.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/profile_step.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/reference_option.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/site_step.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/step_layout.dart';
import 'package:copramis_tool/app/shared/state/stepper_state.dart';
import 'package:copramis_tool/app/shared/widgets/navigation/horizontal_stepper_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Coordinates the registration stepper; individual steps live in focused widgets.
class CertificationRegistrationLaunch {
  const CertificationRegistrationLaunch({
    required this.operation,
    this.draft,
    this.references,
  });

  final OfflineOperation operation;
  final Map<String, dynamic>? draft;
  final Map<String, dynamic>? references;
}

class CertificationRegistrationSetupPage extends ConsumerStatefulWidget {
  const CertificationRegistrationSetupPage({
    super.key,
    required this.operation,
    this.draft,
    this.references,
  });
  final OfflineOperation operation;
  final Map<String, dynamic>? draft;
  final Map<String, dynamic>? references;

  @override
  ConsumerState<CertificationRegistrationSetupPage> createState() =>
      _CertificationRegistrationSetupPageState();
}

class _CertificationRegistrationSetupPageState
    extends ConsumerState<CertificationRegistrationSetupPage> {
  final _repository = CertificationV2LocalRepository();
  final _pageController = PageController();
  final _username = TextEditingController();
  final _accountEmail = TextEditingController();
  final _accountPhone = TextEditingController();
  final _accountIdentityValue = TextEditingController();
  final _accountFirstName = TextEditingController();
  final _accountMiddleName = TextEditingController();
  final _accountLastName = TextEditingController();
  final _identityNumber = TextEditingController();
  final _fullName = TextEditingController();
  final _profilePhone = TextEditingController();
  final _lastName = TextEditingController();
  final _businessName = TextEditingController();
  final _tradingName = TextEditingController();
  final _tinNumber = TextEditingController();
  final _ninNumber = TextEditingController();
  final _brelaNumber = TextEditingController();
  final _profileEmail = TextEditingController();
  final _alternatePhone = TextEditingController();
  final _profileAddress = TextEditingController();
  final _dynamicControllers = <String, TextEditingController>{};

  int _step = 0;
  bool _hasAccount = false;
  bool _hasProfile = false;
  bool _hasProfileIdentifier = true;
  bool _saving = false;
  bool _transitioning = false;
  bool _showAccountErrors = false;
  int _accountValidationTrigger = 0;
  bool _showProfileErrors = false;
  int _profileValidationTrigger = 0;
  bool _showSiteErrors = false;
  int _siteValidationTrigger = 0;
  bool _showDetailsErrors = false;
  int _detailsValidationTrigger = 0;
  String _identityType = 'NIDA';
  String? _accountIdentityType;
  String _partyType = 'INDIVIDUAL';
  String? _accountSex;
  String? _accountAgeGroup;
  String? _profileWardId;
  String? _profileVillageId;
  String? _amcosId;
  bool _belongsToAmcos = false;
  List<RegistrationReferenceOption> _amcos = const [];
  List<RegistrationReferenceOption> _dynamicFields = const [];
  List<RegistrationReferenceOption> _requiredDocumentFields = const [];
  List<RegistrationReferenceOption> _crops = const [];
  List<RegistrationReferenceOption> _villages = const [];
  List<RegistrationReferenceOption> _wards = const [];
  List<RegistrationReferenceOption> _warehouseActivities = const [];
  List<ProducerFarmDraft> _farms = const [];
  List<WarehouseDraft> _warehouses = const [];
  List<PartyDocumentRequirement> _documents = const [];
  Map<String, FileUploadResult?> _documentFiles = const {};
  Map<String, FileUploadResult?> _applicationDocumentFiles = const {};
  FileUploadResult? _producerPhoto;
  final _restoredDynamicValues = <String, String>{};
  String? _draftId;

  bool get _isProducer =>
      widget.operation.registrationType == OfflineRegistrationType.producer;
  String get _subject => _isProducer ? 'Producer' : 'Warehouse Owner';

  @override
  void initState() {
    super.initState();
    _restoreDraft();
    _initialisePhoneDefaults();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(stepperProvider.notifier).initializeSteps([
        const StepData(label: 'Account', stepNumber: 1),
        const StepData(label: 'Business profile', stepNumber: 2),
        StepData(label: _isProducer ? 'Farm' : 'Warehouse', stepNumber: 3),
        const StepData(label: 'Details', stepNumber: 4),
      ]);
    });
    final references = widget.references;
    if (references != null) {
      _applyOperationReferences(references);
    } else {
      _loadOperationReferences();
    }
  }

  void _initialisePhoneDefaults() {
    for (final controller in [_accountPhone, _profilePhone, _alternatePhone]) {
      if (controller.text.trim().isEmpty) controller.text = '0';
    }
  }

  void _restoreDraft() {
    final draft = widget.draft;
    if (draft == null) return;
    final payload = draft['payload'] as Map<String, dynamic>? ?? const {};
    final account = payload['account'] as Map<String, dynamic>? ?? const {};
    final party = payload['party'] as Map<String, dynamic>? ?? const {};
    final identifiers =
        payload['partyIdentifiers'] as Map<String, dynamic>? ?? const {};
    _draftId = draft['client_item_id']?.toString();
    _hasAccount = payload['accountStatus'] == 'EXISTS';
    _hasProfile = payload['partyExists'] is bool
        ? payload['partyExists'] as bool
        : identifiers.isNotEmpty;
    _hasProfileIdentifier = identifiers.isNotEmpty;
    _username.text = account['username']?.toString() ?? '';
    _accountIdentityType = account['identityType']?.toString();
    _accountIdentityValue.text = account['identityValue']?.toString() ?? '';
    _accountFirstName.text = account['firstName']?.toString() ?? '';
    _accountMiddleName.text = account['middleName']?.toString() ?? '';
    _accountLastName.text = account['lastName']?.toString() ?? '';
    _accountPhone.text = CertificationV2Phone.localDisplay(
      account['phone']?.toString(),
    );
    _accountEmail.text = account['email']?.toString() ?? '';
    _accountSex = account['sex']?.toString();
    _accountAgeGroup = account['ageGroup']?.toString();
    _identityType = identifiers.containsKey('tinNumber')
        ? 'TIN'
        : identifiers.containsKey('businessRegistrationNumber')
        ? 'BRELA'
        : 'NIDA';
    _identityNumber.text =
        (identifiers['nin'] ??
                identifiers['tinNumber'] ??
                identifiers['businessRegistrationNumber'] ??
                '')
            .toString();
    // Warehouse-owner uploads require a TIN. Old drafts that used NIDA or
    // BRELA must be corrected rather than accidentally submitting that value
    // as a TIN on their next edit.
    if (!_isProducer && _identityType != 'TIN') {
      _identityType = 'TIN';
      _identityNumber.clear();
    }
    _partyType = party['partyType']?.toString() ?? 'INDIVIDUAL';
    // The profile form deliberately uses user-facing Full name and Business
    // name labels. They map directly to the party contract; never split a
    // legal name into synthetic first/last-name values here.
    _fullName.text = party['legalName']?.toString() ?? '';
    _lastName.text = party['tradingName']?.toString() ?? '';
    _businessName.text = party['legalName']?.toString() ?? '';
    _tradingName.text = party['tradingName']?.toString() ?? '';
    _tinNumber.text = party['tinNumber']?.toString() ?? '';
    _ninNumber.text = party['nin']?.toString() ?? '';
    _brelaNumber.text = party['businessRegistrationNumber']?.toString() ?? '';
    _profileEmail.text = party['email']?.toString() ?? '';
    _profilePhone.text = CertificationV2Phone.localDisplay(
      party['phoneNumber']?.toString(),
    );
    _alternatePhone.text = CertificationV2Phone.localDisplay(
      party['alternatePhoneNumber']?.toString(),
    );
    _profileAddress.text = party['physicalAddress']?.toString() ?? '';
    _profileWardId = party['wardId']?.toString();
    _profileVillageId = party['villageId']?.toString();
    final producer = payload['producer'] as Map<String, dynamic>?;
    _belongsToAmcos = producer?['belongsToAmcos'] == true;
    _amcosId = producer?['primaryAmcosId']?.toString();
    final warehouse = payload['warehouse'] as Map<String, dynamic>?;
    _warehouses = (warehouse?['rows'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => WarehouseDraft.fromPayload(Map<String, dynamic>.from(row)),
        )
        .toList();
    _farms = (producer?['farms'] as List? ?? const [])
        .whereType<Map>()
        .map((farm) => _farmFromPayload(Map<String, dynamic>.from(farm)))
        .whereType<ProducerFarmDraft>()
        .toList();
    final picture = producer?['picture'] as Map?;
    if (picture != null &&
        picture['documentBase64']?.toString().isNotEmpty == true) {
      _producerPhoto = FileUploadResult.fromJson({
        'fileName': picture['documentName'] ?? 'producer_photo.jpg',
        'base64': picture['documentBase64'],
        'mimeType': picture['documentMimeType'] ?? 'image/jpeg',
        'fileSize': (picture['documentBase64'].toString().length * 3) ~/ 4,
        'filePath': '',
      });
    }
    _restoredDynamicValues.addEntries(
      (payload['attributes'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (attribute) => MapEntry(
              attribute['fieldCode']?.toString() ?? '',
              attribute['valueText']?.toString() ?? '',
            ),
          )
          .where((entry) => entry.key.isNotEmpty),
    );
    _applicationDocumentFiles = {
      for (final raw
          in (payload['attributes'] as List? ?? const []).whereType<Map>())
        if (raw['fieldCode']?.toString().isNotEmpty == true &&
            raw['documentBase64']?.toString().isNotEmpty == true)
          raw['fieldCode'].toString(): FileUploadResult.fromJson({
            'fileName': raw['documentName'],
            'base64': raw['documentBase64'],
            'mimeType': raw['documentMimeType'],
            'fileSize': raw['documentSizeBytes'],
          }),
    };
    _documentFiles = {
      for (final raw
          in (party['documents'] as List? ?? const []).whereType<Map>())
        if (raw['documentCode']?.toString().isNotEmpty == true)
          raw['documentCode'].toString(): FileUploadResult.fromJson({
            'fileName': raw['fileName'] ?? raw['documentName'],
            'base64': raw['fileContentBase64'],
            'mimeType': raw['contentType'],
            'fileSize': raw['fileSize'] ?? 0,
            'filePath': raw['filePath'] ?? '',
          }),
    };
  }

  ProducerFarmDraft? _farmFromPayload(Map<String, dynamic> farm) {
    final location = Map<String, dynamic>.from(
      farm['location'] as Map? ?? const {},
    );
    final crops = (farm['crops'] as List? ?? const [])
        .whereType<Map>()
        .map((crop) => crop['cropId']?.toString())
        .whereType<String>()
        .toList();
    final area = (farm['areaValue'] as num?)?.toDouble();
    final wardId = location['wardId']?.toString();
    if (area == null || wardId == null || crops.isEmpty) return null;
    return ProducerFarmDraft(
      name: farm['farmName']?.toString() ?? '',
      wardId: wardId,
      villageId: location['villageId']?.toString(),
      areaValue: area,
      areaUnit: farm['areaUnit']?.toString() ?? 'ACRES',
      cultivatedAreaValue: (farm['cultivatedAreaValue'] as num?)?.toDouble(),
      landTenureCode: farm['landTenureCode']?.toString() ?? 'OWN',
      landTenureOther: farm['landTenureOther']?.toString(),
      farmingPractice: farm['farmingPractice']?.toString(),
      cropIds: crops,
      locationIds: {
        for (final key in ['regionId', 'districtId', 'councilId'])
          if (location[key] != null) key: location[key],
      },
      boundaryPoints: _boundaryPoints(location),
      boundaryCaptureMethod: farm['boundaryCaptureMethod']?.toString(),
      surveyDocument: _fileFromDocument(farm['surveyDocument']),
    );
  }

  FileUploadResult? _fileFromDocument(Object? value) {
    if (value is! Map) return null;
    return FileUploadResult.fromJson({
      'fileName': value['documentName'],
      'base64': value['documentBase64'],
      'mimeType': value['documentMimeType'],
      'fileSize': value['documentSizeBytes'] ?? 0,
      'filePath': value['filePath'] ?? '',
    });
  }

  List<Map<String, double>> _boundaryPoints(Map<String, dynamic> location) {
    final geometry = location['boundaryGeoJson'] as Map?;
    final rings = geometry?['coordinates'] as List?;
    final ring = rings?.isNotEmpty == true ? rings!.first as List? : null;
    if (ring == null) return const [];
    final points = ring.whereType<List>().toList();
    final unique = points.length > 1
        ? points.sublist(0, points.length - 1)
        : points;
    return unique
        .where((point) => point.length >= 2)
        .map((point) {
          final longitude = point[0] as num?;
          final latitude = point[1] as num?;
          return longitude == null || latitude == null
              ? null
              : {
                  'longitude': longitude.toDouble(),
                  'latitude': latitude.toDouble(),
                };
        })
        .whereType<Map<String, double>>()
        .toList();
  }

  Future<void> _loadOperationReferences() async {
    try {
      final payloads = await Future.wait([
        _repository.loadReferenceData(
          operationId: widget.operation.id,
          kind: 'amcos',
        ),
        _repository.loadReferenceData(
          operationId: widget.operation.id,
          kind: 'field-specs',
        ),
        _repository.loadReferenceData(
          operationId: widget.operation.id,
          kind: 'crops',
        ),
        _repository.loadReferenceData(
          operationId: widget.operation.id,
          kind: 'locations',
        ),
        _repository.loadReferenceData(
          operationId: widget.operation.id,
          kind: 'documents',
        ),
        _repository.loadReferenceData(
          operationId: widget.operation.id,
          kind: 'warehouse-activities',
        ),
      ]);
      _applyOperationReferences({
        'amcos': payloads[0],
        'field-specs': payloads[1],
        'crops': payloads[2],
        'locations': payloads[3],
        'documents': payloads[4],
        'warehouse-activities': payloads[5],
      });
    } catch (_) {
      // Direct navigation can still render a form while cached references load.
    }
  }

  void _applyOperationReferences(Map<String, dynamic> references) {
    // Current API: { version, cooperatives: [...] }. Keep `amcos` as a
    // fallback only so an already-synced older cache remains readable.
    final amcos = _toOptions(references['amcos'], const [
      'cooperatives',
      'amcos',
    ]);
    final fields = _toOptions(references['field-specs'], const [
      'fieldSpecs',
      'fields',
    ], useFieldCodeAsId: true);
    final attributeFields = fields
        .where((field) => field.data['fieldKind'] == 'ATTRIBUTE')
        .toList();
    final documentFields = fields
        .where((field) => field.data['fieldKind'] == 'DOCUMENT')
        .toList();
    final crops = _toOptions(references['crops'], const ['crops']);
    final villages = _toOptions(references['locations'], const ['villages']);
    // Current API separates the assigned ward scope from its ancestors:
    // { wards: [...], ancestors: [...], villages: [...] }.
    // `hierarchy` remains a fallback for a cache written by the previous API.
    final locationPayload = references['locations'];
    final assignedWards = _toOptions(locationPayload, const ['wards']);
    final wards = assignedWards.isNotEmpty
        ? assignedWards
        : _toOptions(locationPayload, const [
            'hierarchy',
          ]).where((location) => location.data['level'] == 'WARD').toList();
    final documents = _toDocuments(references['documents']);
    final warehouseActivities = _toWarehouseActivities(
      references['warehouse-activities'],
    );
    if (!mounted) return;
    setState(() {
      _amcos = amcos;
      _dynamicFields = attributeFields;
      _requiredDocumentFields = documentFields;
      _crops = crops;
      _villages = villages;
      _wards = wards;
      _warehouseActivities = warehouseActivities;
      _documents = documents;
      for (final field in attributeFields) {
        _dynamicControllers.putIfAbsent(
          field.id,
          () => TextEditingController(
            text: _restoredDynamicValues[field.id] ?? '',
          ),
        );
      }
    });
  }

  List<RegistrationReferenceOption> _toOptions(
    dynamic payload,
    List<String> keys, {
    bool useFieldCodeAsId = false,
  }) {
    final rows = payload is List
        ? payload
        : payload is Map<String, dynamic>
        ? payload['content'] ??
              payload['data'] ??
              _firstList(payload, keys) ??
              const []
        : const [];
    if (rows is! List) return const [];
    return rows.whereType<Map>().map((row) {
      final value = Map<String, dynamic>.from(row);
      return RegistrationReferenceOption(
        // Field specifications must submit their wire fieldCode; UUIDs are
        // catalogue ids only. Crop responses use commonName, not name.
        id: '${useFieldCodeAsId ? value['fieldCode'] ?? value['id'] : value['id'] ?? value['fieldCode'] ?? value['code'] ?? value['name']}',
        label:
            '${value['label'] ?? value['commonName'] ?? value['name'] ?? value['displayName'] ?? value['code']}',
        wardId: value['wardId']?.toString(),
        data: value,
      );
    }).toList();
  }

  List<dynamic>? _firstList(Map<String, dynamic> payload, List<String> keys) {
    for (final key in keys) {
      if (payload[key] is List) return payload[key] as List;
    }
    return null;
  }

  List<RegistrationReferenceOption> _toWarehouseActivities(dynamic payload) {
    final rows = payload is List
        ? payload
        : payload is Map<String, dynamic>
        ? payload['content'] ?? payload['data'] ?? const []
        : const [];
    if (rows is! List) return const [];
    return rows.whereType<Map>().expand((rawDomain) {
      final domain = Map<String, dynamic>.from(rawDomain);
      final domainName = domain['domainName']?.toString() ?? 'Warehouse';
      final activities = domain['activities'];
      if (activities is! List) return const <RegistrationReferenceOption>[];
      return activities.whereType<Map>().map((rawActivity) {
        final activity = Map<String, dynamic>.from(rawActivity);
        return RegistrationReferenceOption(
          id: activity['id'].toString(),
          label: '$domainName · ${activity['name'] ?? 'Activity'}',
          data: {'domainId': domain['domainId']},
        );
      });
    }).toList();
  }

  List<PartyDocumentRequirement> _toDocuments(dynamic payload) {
    final rows = payload is List
        ? payload
        : payload is Map<String, dynamic>
        ? payload['content'] ?? payload['data'] ?? const []
        : const [];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map(
          (row) =>
              PartyDocumentRequirement.fromJson(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  Future<void> _next() async {
    if (_saving || _transitioning) return;
    if (!_isCurrentStepValid()) return;
    if (_step == 3) {
      await _saveDraft(status: 'READY_TO_SYNC', closeAfterSave: true);
      return;
    }
    setState(() => _transitioning = true);
    try {
      await _moveTo(_step + 1);
    } finally {
      if (mounted) setState(() => _transitioning = false);
    }
  }

  void _back() {
    if (_step > 0) _moveTo(_step - 1);
  }

  Future<void> _moveTo(int target) async {
    final movingForward = target > _step;
    setState(() => _step = target);
    final stepper = ref.read(stepperProvider.notifier);
    if (movingForward) {
      stepper.completeCurrentStep();
    } else {
      stepper.goToStep(target + 1);
    }
    await _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  bool _isCurrentStepValid() {
    final missing = switch (_step) {
      0 =>
        _hasAccount
            ? _username.text.trim().isEmpty
            : _accountFirstName.text.trim().isEmpty ||
                  _accountLastName.text.trim().isEmpty ||
                  CertificationV2Phone.validate(_accountPhone.text) != null ||
                  (_accountIdentityValue.text.trim().isNotEmpty &&
                      _accountIdentityType == null) ||
                  _accountSex == null ||
                  _accountAgeGroup == null,
      1 =>
        _hasProfile && _hasProfileIdentifier
            ? _identityNumber.text.trim().isEmpty ||
                  (!_isProducer && _identityType != 'TIN')
            : _newProfileMissing,
      2 =>
        _isProducer
            ? _farms.isEmpty ||
                  _farms.any((farm) => farm.farmingPractice == null)
            : _warehouses.isEmpty,
      3 =>
        _hasRequiredDynamicFieldMissing ||
            _requiredDocumentFields.any(
              (field) =>
                  field.data['isRequired'] == true &&
                  _applicationDocumentFiles[field.id] == null,
            ),
      _ => false,
    };
    if (!missing) return true;
    if (_step == 0) {
      setState(() {
        _showAccountErrors = true;
        _accountValidationTrigger++;
      });
    } else if (_step == 1) {
      setState(() {
        _showProfileErrors = true;
        _profileValidationTrigger++;
      });
    } else if (_step == 2) {
      setState(() {
        _showSiteErrors = true;
        _siteValidationTrigger++;
      });
    } else if (_step == 3) {
      setState(() {
        _showDetailsErrors = true;
        _detailsValidationTrigger++;
      });
    }
    return false;
  }

  bool get _hasRequiredDynamicFieldMissing => _dynamicFields
      .where((field) => field.data['isRequired'] == true)
      .any((field) {
        final value = _dynamicControllers[field.id]?.text.trim() ?? '';
        return value.isEmpty ||
            (field.data['dataType'] == 'MULTI_SELECT' && value == '[]');
      });

  bool get _newProfileMissing {
    final requiredDocuments = _documents.where(
      (document) => document.partyType == _partyType && document.required,
    );
    final documentsMissing = requiredDocuments.any(
      (document) => _documentFiles[document.code] == null,
    );
    final commonMissing =
        CertificationV2Phone.validate(_profilePhone.text) != null ||
        CertificationV2Phone.validate(_alternatePhone.text, required: false) !=
            null ||
        _profileAddress.text.trim().isEmpty ||
        _profileWardId == null ||
        _profileVillageId == null;
    if (_partyType == 'COMPANY') {
      return commonMissing ||
          _businessName.text.trim().isEmpty ||
          _tradingName.text.trim().isEmpty ||
          _tinNumber.text.trim().isEmpty ||
          _brelaNumber.text.trim().isEmpty ||
          documentsMissing;
    }
    return commonMissing ||
        _fullName.text.trim().isEmpty ||
        _lastName.text.trim().isEmpty ||
        (!_isProducer && _tinNumber.text.trim().isEmpty) ||
        documentsMissing;
  }

  Future<void> _saveDraft({
    String status = 'DRAFT',
    bool closeAfterSave = false,
  }) async {
    setState(() => _saving = true);
    final payload = _payload();
    _draftId = await _repository.saveDraft(
      operationId: widget.operation.id,
      registrationType: _isProducer ? 'PRODUCER' : 'WAREHOUSE_OWNER',
      payload: payload,
      clientItemId: _draftId,
      status: status,
    );
    final party = payload['party'] as Map<String, dynamic>?;
    debugPrint(
      '💾 [CertificationV2] Local draft ${_draftId ?? 'unknown'} saved '
      '(${party?['legalName'] ?? 'no legal name'} → '
      '${party?['tradingName'] ?? 'no business name'})',
    );
    notifyCertificationDraftStatusChanged();
    if (!mounted) return;
    setState(() => _saving = false);
    if (closeAfterSave) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            CertificationRegistrationSuccessDialog(subject: _subject),
      );
      if (mounted) Navigator.pop(context);
      return;
    }
    Navigator.pop(context, true);
  }

  Map<String, dynamic> _payload() => {
    'operationId': widget.operation.id,
    'accountStatus': _hasAccount ? 'EXISTS' : 'NEW',
    'account': {
      if (_hasAccount) 'username': _username.text.trim(),
      if (!_hasAccount && _accountIdentityValue.text.trim().isNotEmpty)
        'identityType': _accountIdentityType,
      if (!_hasAccount && _accountIdentityValue.text.trim().isNotEmpty)
        'identityValue': _accountIdentityValue.text.trim(),
      if (!_hasAccount) 'firstName': _accountFirstName.text.trim(),
      if (!_hasAccount && _accountMiddleName.text.trim().isNotEmpty)
        'middleName': _accountMiddleName.text.trim(),
      if (!_hasAccount) 'lastName': _accountLastName.text.trim(),
      if (!_hasAccount && CertificationV2Phone.hasValue(_accountPhone.text))
        'phone': CertificationV2Phone.canonical(_accountPhone.text),
      if (!_hasAccount && _accountEmail.text.trim().isNotEmpty)
        'email': _accountEmail.text.trim(),
      if (!_hasAccount) 'sex': _accountSex,
      if (!_hasAccount) 'ageGroup': _accountAgeGroup,
    },
    if (_hasProfile && _hasProfileIdentifier)
      'partyIdentifiers': _partyIdentifiers,
    if (!_hasProfile || !_hasProfileIdentifier) 'party': _newPartyPayload,
    'partyExists': _hasProfile,
    if (_isProducer)
      'producer': {
        'totalAreaAcres': _totalAreaAcres,
        if (_producerPhoto != null)
          'picture': {
            'documentName': _producerPhoto!.fileName,
            'documentMimeType': _producerPhoto!.mimeType,
            'documentBase64': _producerPhoto!.base64String,
          },
        'farms': _farms.map((farm) => farm.toPayload()).toList(),
        'belongsToAmcos': _belongsToAmcos,
        if (_belongsToAmcos && _amcosId != null) 'primaryAmcosId': _amcosId,
      }
    else
      'warehouse': {
        'rows': _warehouses.map((warehouse) => warehouse.toPayload()).toList(),
      },
    'attributes': [
      for (final entry in _dynamicControllers.entries)
        if (entry.value.text.trim().isNotEmpty)
          {'fieldCode': entry.key, 'valueText': entry.value.text.trim()},
      for (final entry in _applicationDocumentFiles.entries)
        if (entry.value != null)
          {
            'fieldCode': entry.key,
            'documentBase64': entry.value!.base64String,
            'documentName': entry.value!.fileName,
            'documentMimeType': entry.value!.mimeType,
            'documentSizeBytes': entry.value!.fileSize,
          },
    ],
    'validationState': 'PENDING_SYNC_VALIDATION',
  };

  Map<String, dynamic> get _partyIdentifiers => {
    if (_identityType == 'NIDA') 'nin': _identityNumber.text.trim(),
    if (_identityType == 'TIN') 'tinNumber': _identityNumber.text.trim(),
    if (_identityType == 'BRELA')
      'businessRegistrationNumber': _identityNumber.text.trim(),
  };

  Map<String, dynamic> get _newPartyPayload => {
    'partyType': _partyType,
    'legalName': _partyType == 'COMPANY'
        ? _businessName.text.trim()
        : _fullName.text.trim(),
    'tradingName': _partyType == 'COMPANY'
        ? _tradingName.text.trim()
        : _lastName.text.trim(),
    if (_partyType == 'COMPANY')
      'businessRegistrationNumber': _brelaNumber.text.trim(),
    if (_profileEmail.text.trim().isNotEmpty)
      'email': _profileEmail.text.trim(),
    'phoneNumber': CertificationV2Phone.canonical(_profilePhone.text),
    if (CertificationV2Phone.hasValue(_alternatePhone.text))
      'alternatePhoneNumber': CertificationV2Phone.canonical(
        _alternatePhone.text,
      ),
    'physicalAddress': _profileAddress.text.trim(),
    ..._profileLocation,
    if (_partyType == 'COMPANY' || !_isProducer)
      'tinNumber': _tinNumber.text.trim(),
    if (_partyType == 'INDIVIDUAL' && _ninNumber.text.trim().isNotEmpty)
      'nin': _ninNumber.text.trim(),
    'documents': _partyDocuments,
  };

  Map<String, dynamic> get _profileLocation {
    final village = _villages.where((item) => item.id == _profileVillageId);
    if (village.isEmpty) {
      return {'wardId': _profileWardId, 'villageId': _profileVillageId};
    }
    final location = village.first.data;
    return {
      'regionId': location['regionId'],
      'districtId': location['districtId'],
      'councilId': location['councilId'],
      'wardId': _profileWardId,
      'villageId': _profileVillageId,
    };
  }

  List<Map<String, dynamic>> get _partyDocuments =>
      _documentFiles.entries.where((entry) => entry.value != null).map((entry) {
        final file = entry.value!;
        return {
          'documentCode': entry.key,
          'documentName': file.fileName,
          'requiredDocumentCode': entry.key,
          'fileName': file.fileName,
          'contentType': file.mimeType,
          'fileContentBase64': file.base64String,
        };
      }).toList();

  double get _totalAreaAcres => _farms.fold(
    0,
    (total, farm) =>
        total +
        (farm.areaUnit == 'HECTARES'
            ? farm.areaValue * 2.47105
            : farm.areaValue),
  );

  @override
  void dispose() {
    _pageController.dispose();
    for (final field in [
      _username,
      _accountEmail,
      _accountPhone,
      _accountIdentityValue,
      _accountFirstName,
      _accountMiddleName,
      _accountLastName,
      _identityNumber,
      _fullName,
      _profilePhone,
      _lastName,
      _businessName,
      _tradingName,
      _tinNumber,
      _ninNumber,
      _brelaNumber,
      _profileEmail,
      _alternatePhone,
      _profileAddress,
      ..._dynamicControllers.values,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: _step == 0 ? 'Close registration' : 'Previous step',
        onPressed: _saving || _transitioning
            ? null
            : _step == 0
            ? () => Navigator.pop(context)
            : _back,
      ),
      title: Text('Register $_subject'),
    ),
    body: SafeArea(
      child: Column(
        children: [
          const HorizontalStepperWidget(),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _accountStep(),
                _profileStep(),
                _siteStep(),
                _detailsStep(),
              ],
            ),
          ),
          RegistrationNavigationBar(
            step: _step,
            busy: _saving || _transitioning,
            onSaveDraft: _saveDraft,
            onContinue: _next,
            continueEnabled:
                _step != 2 ||
                (_isProducer ? _farms.isNotEmpty : _warehouses.isNotEmpty),
            continueHint:
                _step == 2 &&
                    (_isProducer ? _farms.isEmpty : _warehouses.isEmpty)
                ? 'Add at least one ${_isProducer ? 'farm' : 'warehouse'} before continuing.'
                : null,
          ),
        ],
      ),
    ),
  );

  Widget _accountStep() => RegistrationAccountStep(
    subject: _subject,
    hasAccount: _hasAccount,
    username: _username,
    email: _accountEmail,
    phone: _accountPhone,
    identityType: _accountIdentityType,
    identityValue: _accountIdentityValue,
    firstName: _accountFirstName,
    middleName: _accountMiddleName,
    lastName: _accountLastName,
    sex: _accountSex,
    ageGroup: _accountAgeGroup,
    onChoiceChanged: (value) => setState(() => _hasAccount = value),
    onIdentityTypeChanged: (value) =>
        setState(() => _accountIdentityType = value),
    onSexChanged: (value) => setState(() => _accountSex = value),
    onAgeGroupChanged: (value) => setState(() => _accountAgeGroup = value),
    showErrors: _showAccountErrors,
    validationTrigger: _accountValidationTrigger,
  );
  Widget _profileStep() => RegistrationProfileStep(
    subject: _subject,
    operation: widget.operation,
    hasProfile: _hasProfile,
    hasProfileIdentifier: _hasProfileIdentifier,
    identityType: _identityType,
    identityNumber: _identityNumber,
    partyType: _partyType,
    firstName: _fullName,
    lastName: _lastName,
    businessName: _businessName,
    tradingName: _tradingName,
    tinNumber: _tinNumber,
    ninNumber: _ninNumber,
    brelaNumber: _brelaNumber,
    email: _profileEmail,
    phone: _profilePhone,
    alternatePhone: _alternatePhone,
    address: _profileAddress,
    wardId: _profileWardId,
    villageId: _profileVillageId,
    villages: _villages,
    wards: _wards,
    documents: _documents,
    documentFiles: _documentFiles,
    onChoiceChanged: (value) => setState(() {
      _hasProfile = value;
      _hasProfileIdentifier = value;
      if (!_isProducer) _identityType = 'TIN';
    }),
    onProfileIdentifierChanged: (value) => setState(() {
      _hasProfileIdentifier = value;
      if (!_isProducer) _identityType = 'TIN';
    }),
    onIdentityTypeChanged: (value) =>
        setState(() => _identityType = !_isProducer ? 'TIN' : value),
    onPartyTypeChanged: (value) => setState(() => _partyType = value),
    onWardChanged: (value) => setState(() {
      _profileWardId = value;
      _profileVillageId = null;
    }),
    onVillageChanged: (value) => setState(() => _profileVillageId = value),
    onDocumentsChanged: (files) => setState(() => _documentFiles = files),
    showErrors: _showProfileErrors,
    validationTrigger: _profileValidationTrigger,
    requireTin: !_isProducer,
  );
  Widget _siteStep() => RegistrationSiteStep(
    operation: widget.operation,
    isProducer: _isProducer,
    crops: _crops,
    villages: _villages,
    wards: _wards,
    farms: _farms,
    onFarmsChanged: (farms) => setState(() {
      _farms = farms;
      if (farms.isNotEmpty) _showSiteErrors = false;
    }),
    warehouses: _warehouses,
    warehouseActivities: _warehouseActivities,
    onWarehousesChanged: (warehouses) => setState(() {
      _warehouses = warehouses;
      if (warehouses.isNotEmpty) _showSiteErrors = false;
    }),
    showErrors: _showSiteErrors,
    validationTrigger: _siteValidationTrigger,
  );
  Widget _detailsStep() => RegistrationOperationDetailsStep(
    operationName: widget.operation.name,
    operationId: widget.operation.id,
    amcos: _amcos,
    amcosId: _amcosId,
    dynamicFields: _dynamicFields,
    dynamicControllers: _dynamicControllers,
    documentFields: _requiredDocumentFields,
    documentFiles: _applicationDocumentFiles,
    isProducer: _isProducer,
    producerPhoto: _producerPhoto,
    belongsToAmcos: _belongsToAmcos,
    warehouses: _warehouses,
    wards: _wards,
    warehouseActivities: _warehouseActivities,
    onAmcosChanged: (value) => setState(() => _amcosId = value),
    onBelongsToAmcosChanged: (value) => setState(() {
      _belongsToAmcos = value;
      if (!value) _amcosId = null;
    }),
    onDocumentsChanged: (files) =>
        setState(() => _applicationDocumentFiles = files),
    onProducerPhotoChanged: (photo) => setState(() => _producerPhoto = photo),
    showErrors: _showDetailsErrors,
    validationTrigger: _detailsValidationTrigger,
  );
}

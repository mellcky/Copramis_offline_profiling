import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/database/database_constants.dart';
import '../../../../shared/services/location_service.dart';
import '../../../../shared/services/location_readiness_prompt.dart';
import '../../../../core/themes/app_theme.dart';
import '../../models/stock_models.dart';
import '../../providers/stock_traceability_providers.dart';
import '../widgets/stock_dynamic_form_field.dart';
import '../widgets/stock_form_section.dart';
import '../widgets/stock_grower_selector.dart';
import '../widgets/stock_load_error.dart';
import '../widgets/stock_location_capture.dart';
import '../widgets/stock_event_editor_body.dart';
import '../widgets/stock_leave_dialog.dart';

class StockAddEventPage extends ConsumerStatefulWidget {
  const StockAddEventPage({super.key, required this.event, this.editId});

  final StockEventType event;
  final int? editId;

  @override
  ConsumerState<StockAddEventPage> createState() => _StockAddEventPageState();
}

class _StockAddEventPageState extends ConsumerState<StockAddEventPage>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _notes = TextEditingController();
  final _controllers = <String, TextEditingController>{};
  final _values = <String, dynamic>{};
  final _methodIds = <String>{};
  List<StockFormConfig> _availableForms = const [];
  DateTime _date = DateTime.now();
  StockGrowerSelection? _grower;
  String? _activityId;
  double? _latitude;
  double? _longitude;
  String? _geoLocation;
  String? _locationError;
  int? _localId;
  bool _saving = false;
  bool _restoring = false;
  bool _capturingLocation = false;
  bool _recheckLocationOnResume = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _localId = widget.editId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeForm();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notes.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _initializeForm() async {
    _recheckLocationOnResume = await promptForLocationReadiness(context);
    if (!mounted) return;
    if (_localId != null) {
      await _restore();
    } else {
      await _captureLocation();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_recheckLocationOnResume) return;
    _recheckLocationOnResume = false;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _recheckLocationOnResume = await promptForLocationReadiness(context);
      if (!_recheckLocationOnResume &&
          mounted &&
          (_latitude == null || _longitude == null)) {
        await _captureLocation();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final forms = ref.watch(stockFormsProvider(widget.event.id));
    final growers = ref.watch(stockBbtGrowersProvider);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => _leave(),
      child: Scaffold(
        backgroundColor: AppTheme.backgroundWhite,
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close), onPressed: _leave),
          centerTitle: true,
          title: Text(
            widget.event.eventName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          actions: [
            SizedBox(
              width: 124,
              child: StockLocationCapture(
                latitude: _latitude,
                longitude: _longitude,
                isCapturing: _capturingLocation,
                error: _locationError,
                onRetry: _captureLocation,
              ),
            ),
          ],
        ),
        body: _restoring
            ? const Center(child: CircularProgressIndicator())
            : forms.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => StockLoadError(message: '$e', onRetry: _retry),
                data: (items) => growers.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) =>
                      StockLoadError(message: '$e', onRetry: _retry),
                  data: (saved) => _body(items, saved),
                ),
              ),
      ),
    );
  }

  Widget _body(
    List<StockFormConfig> forms,
    List<Map<String, dynamic>> growers,
  ) {
    _availableForms = forms;
    return StockEventEditorBody(
      formKey: _formKey,
      forms: forms,
      growers: growers,
      grower: _grower,
      notes: _notes,
      dateLabel: _dateLabel,
      onPickDate: _pickDate,
      formSections: forms.map(_buildForm).toList(),
      eventTypeId: widget.event.id,
      activityId: _activityId,
      methodIds: _methodIds,
      onGrowerChanged: (value) => setState(() {
        _grower = value;
        _geoLocation = value?.geoLocation;
      }),
      onActivityChanged: (value) => setState(() {
        _activityId = value;
        _methodIds.clear();
      }),
      onMethodChanged: (id) => setState(
        () => _methodIds.contains(id)
            ? _methodIds.remove(id)
            : _methodIds.add(id),
      ),
      isSaving: _saving,
      onSaveDraft: () => _save(forms, isDraft: true),
      onSave: () => _save(forms, isDraft: false),
    );
  }

  Widget _buildForm(StockFormConfig form) => StockFormSection(
    title: form.name,
    icon: Icons.assignment_outlined,
    children: form.fields.map((field) {
      final key = _key(form, field);
      return StockDynamicFormField(
        field: field,
        controller: _controllers.putIfAbsent(
          key,
          () => TextEditingController(text: _values[key]?.toString() ?? ''),
        ),
        dropdownValue: _values[key],
        checkboxValue: _values[key] == true,
        onDropdownChanged: (value) => setState(() => _values[key] = value),
        onCheckboxChanged: (value) => setState(() => _values[key] = value),
      );
    }).toList(),
  );

  Future<void> _restore() async {
    setState(() => _restoring = true);
    final draft = await ref
        .read(stockSubmissionEditorRepoProvider)
        .load(_localId!);
    if (!mounted || draft == null) return;
    final activity = draft.activities.isEmpty ? null : draft.activities.first;
    setState(() {
      _date = DateTime.tryParse(draft.eventDate) ?? _date;
      _notes.text = draft.notes ?? '';
      _grower =
          draft.growerId == null || draft.farmId == null || draft.cropId == null
          ? null
          : StockGrowerSelection(
              growerId: draft.growerId!,
              farmId: draft.farmId!,
              cropId: draft.cropId!,
              traceCode: draft.traceCode,
              traceabilityMasterId: draft.traceabilityMasterId,
              geoLocation: draft.geoLocation,
            );
      _latitude = draft.latitude;
      _longitude = draft.longitude;
      _geoLocation = draft.geoLocation;
      _activityId = activity?.activityIds.isEmpty == false
          ? activity!.activityIds.first
          : null;
      _methodIds
        ..clear()
        ..addAll(activity?.operationMethodIds ?? const []);
      for (final form in draft.formDataByNo.entries) {
        for (final value in form.value.entries) {
          final key = '${form.key}:${value.key}';
          _values[key] = value.value;
          _controllers[key]?.text = value.value?.toString() ?? '';
        }
      }
      _restoring = false;
    });
    if (_latitude == null || _longitude == null) {
      await _captureLocation();
    }
  }

  Future<void> _save(
    List<StockFormConfig> forms, {
    required bool isDraft,
  }) async {
    if (!isDraft &&
        (!(_formKey.currentState?.validate() ?? false) || _grower == null)) {
      return;
    }
    if (!isDraft && (_latitude == null || _longitude == null)) {
      await _captureLocation();
      if (_latitude == null || _longitude == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location is required before saving this event.'),
            ),
          );
        }
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final selected = _grower;
      await ref
          .read(stockSubmissionEditorRepoProvider)
          .save(
            localId: _localId,
            status: isDraft ? SyncStatus.draft : SyncStatus.pending,
            draft: StockSubmissionDraft(
              eventTypeId: widget.event.id,
              eventCode: widget.event.eventCode,
              eventDate: _eventDatePayload,
              growerId: selected?.growerId,
              farmId: selected?.farmId,
              cropId: selected?.cropId,
              traceCode: selected?.traceCode,
              traceabilityMasterId: selected?.traceabilityMasterId,
              notes: _notes.text.trim(),
              latitude: _latitude,
              longitude: _longitude,
              geoLocation: _geoLocation ?? selected?.geoLocation,
              activities: _activityId == null
                  ? const []
                  : [
                      StockSubmissionActivityDraft(
                        activityIds: [_activityId!],
                        operationMethodIds: _methodIds.toList(),
                      ),
                    ],
              formDataByNo: {
                for (final form in forms) form.formNo: _formValues(form),
              },
            ),
          );
      _refresh();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDraft ? 'Draft saved.' : 'Stock event saved for offline sync.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save this stock event.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Map<String, dynamic> _formValues(StockFormConfig form) => {
    for (final field in form.fields)
      field.name: field.type == 'select' || field.type == 'boolean'
          ? _values[_key(form, field)]
          : _controllers[_key(form, field)]?.text.trim(),
  };

  Future<void> _captureLocation() async {
    if (_capturingLocation) return;
    if (mounted) {
      setState(() {
        _capturingLocation = true;
        _locationError = null;
      });
    }

    final result = await LocationService.getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _capturingLocation = false;
      if (result.isSuccess) {
        _latitude = result.latitude;
        _longitude = result.longitude;
        _locationError = null;
      } else {
        _locationError = result.error ?? 'Could not capture location';
      }
    });
  }

  Future<void> _leave() async {
    switch (await showStockLeaveDialog(context)) {
      case StockLeaveChoice.discard:
        if (mounted) Navigator.of(context).pop();
      case StockLeaveChoice.saveDraft:
        _save(_availableForms, isDraft: true);
      case StockLeaveChoice.keepEditing:
        break;
    }
  }

  String get _dateLabel =>
      MaterialLocalizations.of(context).formatMediumDate(_date);

  String get _eventDatePayload {
    final month = _date.month.toString().padLeft(2, '0');
    final day = _date.day.toString().padLeft(2, '0');
    return '${_date.year}-$month-$day';
  }

  String _key(StockFormConfig form, StockFormField field) =>
      '${form.formNo}:${field.name}';
  void _retry() {
    ref.invalidate(stockFormsProvider(widget.event.id));
    ref.invalidate(stockBbtGrowersProvider);
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (value != null) {
      setState(() => _date = value);
    }
  }

  void _refresh() {
    ref.invalidate(stockSubmissionsForEventProvider(widget.event.id));
    ref.invalidate(stockRecentSubmissionsProvider);
    ref.invalidate(stockCountsProvider);
    ref.invalidate(stockEventsByCategoryProvider(widget.event.category));
  }
}

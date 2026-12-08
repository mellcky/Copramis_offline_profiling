import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/internet_status_stream_provider.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';
import '../../../../shared/widgets/buttons/shared_button.dart';
import '../../../../shared/widgets/forms/custom_text_field.dart';
import '../../models/stock_schedule_models.dart';
import '../../providers/stock_schedule_providers.dart';
import '../widgets/stock_schedule_card.dart';

class StockScheduleCreatePage extends ConsumerStatefulWidget {
  const StockScheduleCreatePage({super.key});

  @override
  ConsumerState<StockScheduleCreatePage> createState() =>
      _StockScheduleCreatePageState();
}

class _StockScheduleCreatePageState
    extends ConsumerState<StockScheduleCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _growersController = TextEditingController();
  final _regions = <StockScheduleLocation>[];
  final _districts = <StockScheduleLocation>[];
  final _councils = <StockScheduleLocation>[];
  final _wards = <StockScheduleLocation>[];
  final _villages = <StockScheduleLocation>[];
  StockScheduleLocation? _region;
  StockScheduleLocation? _district;
  StockScheduleLocation? _council;
  StockScheduleLocation? _ward;
  StockScheduleLocation? _village;
  String? _locationLoadError;
  bool _loadingRegions = true;
  String? _loadingLocationLevel;
  bool _submitting = false;
  final _queue = <StockScheduleEntry>[];
  DateTime _plannedDate = DateTime.now();
  int? _editingIndex;
  @override
  void initState() {
    super.initState();
    _loadRegions();
  }

  @override
  void dispose() {
    _growersController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasInternet = ref.watch(hasInternetConnectionProvider);
    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(
        title: const Text(
          'Create Visit Schedule',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 132),
            children: [
              _OnlineNotice(hasInternet: hasInternet),
              const SizedBox(height: 16),
              _ScheduleStepCard(
                number: '1',
                title: 'Visit date',
                icon: Icons.calendar_month_outlined,
                child: _DateSelector(date: _plannedDate, onTap: _pickDate),
              ),
              const SizedBox(height: 14),
              _ScheduleStepCard(
                number: '2',
                title: 'Visit location',
                icon: Icons.place_outlined,
                child: Column(
                  children: [
                    if (_locationLoadError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _locationLoadError!,
                                style: const TextStyle(
                                  color: AppColors.destructive,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _loadingRegions ? null : _loadRegions,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    if (_loadingRegions)
                      const _LocationLoading(message: 'Loading regions...')
                    else
                      _LocationDropdown(
                        label: 'Region',
                        value: _region,
                        options: _regions,
                        onChanged: _selectRegion,
                      ),
                    if (_loadingLocationLevel == 'DISTRICT')
                      const _LocationLoading(message: 'Loading districts...')
                    else if (_region != null)
                      _LocationDropdown(
                        label: 'District',
                        value: _district,
                        options: _districts,
                        onChanged: _selectDistrict,
                      ),
                    if (_loadingLocationLevel == 'COUNCIL')
                      const _LocationLoading(message: 'Loading councils...')
                    else if (_district != null)
                      _LocationDropdown(
                        label: 'Council',
                        value: _council,
                        options: _councils,
                        onChanged: _selectCouncil,
                      ),
                    if (_loadingLocationLevel == 'WARD')
                      const _LocationLoading(message: 'Loading wards...')
                    else if (_council != null)
                      _LocationDropdown(
                        label: 'Ward',
                        value: _ward,
                        options: _wards,
                        onChanged: _selectWard,
                      ),
                    if (_loadingLocationLevel == 'VILLAGE')
                      const _LocationLoading(message: 'Loading villages...')
                    else if (_ward != null)
                      _LocationDropdown(
                        label: 'Village',
                        value: _village,
                        options: _villages,
                        onChanged: (value) => setState(() => _village = value),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _ScheduleStepCard(
                number: '3',
                title: 'Planned growers',
                icon: Icons.groups_2_outlined,
                child: CustomTextField(
                  controller: _growersController,
                  labelText: 'Number of planned growers',
                  hintText: '5',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.done,
                  validator: (value) {
                    final count = int.tryParse(value ?? '');
                    if (count == null || count < 1) {
                      return 'Enter at least 1 planned grower';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 14),
              _ScheduleStepCard(
                number: '4',
                title: 'Visit plan',
                icon: Icons.playlist_add_check_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SharedButton(
                      height: 48,
                      type: ButtonType.outlined,
                      color: AppColors.primary,
                      borderColor: AppColors.primary.withValues(alpha: 0.45),
                      disabled: !hasInternet,
                      onPressed: hasInternet ? _addOrUpdateEntry : null,
                      leadingIcon: Icon(
                        _editingIndex == null
                            ? Icons.add_rounded
                            : Icons.done_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      label: Text(
                        _editingIndex == null
                            ? 'Add schedule entry'
                            : 'Update schedule entry',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_queue.isEmpty)
                      Text(
                        'Add visits to your plan, then submit them together.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: Colors.grey.shade600,
                        ),
                      )
                    else
                      ..._queue.indexed.map(
                        (item) => _QueuedScheduleTile(
                          index: item.$1,
                          entry: item.$2,
                          onEdit: () => _editEntry(item.$1),
                          onRemove: () => _removeEntry(item.$1),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: SharedButton(
          color: AppColors.primary,
          isLoading: _submitting,
          disabled: _submitting || !hasInternet || _queue.isEmpty,
          onPressed: !_submitting && hasInternet && _queue.isNotEmpty
              ? _submitSchedules
              : null,
          leadingIcon: _submitting
              ? null
              : const Icon(Icons.cloud_upload_outlined, color: Colors.white),
          label: Text(
            _submitting
                ? 'Submitting schedules...'
                : _queue.length == 1
                ? 'Submit schedule'
                : 'Submit ${_queue.length} schedules',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }

  String get _locationLabel => [
    _region,
    _district,
    _council,
    _ward,
    _village,
  ].whereType<StockScheduleLocation>().map((item) => item.name).join(', ');

  Future<void> _loadRegions() async {
    setState(() {
      _loadingRegions = true;
      _locationLoadError = null;
      _loadingLocationLevel = null;
      _clearLocation();
    });
    try {
      final values = await ref
          .read(stockScheduleRepositoryProvider)
          .getLocations('REGION');
      if (mounted) {
        setState(() {
          _regions
            ..clear()
            ..addAll(values);
          _locationLoadError = values.isEmpty
              ? 'No regions available. Please retry.'
              : null;
          _loadingRegions = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _regions.clear();
          _loadingRegions = false;
          _locationLoadError =
              'Could not load regions. Check your connection and retry.';
        });
      }
    }
  }

  Future<void> _selectRegion(StockScheduleLocation? value) async {
    setState(() {
      _region = value;
      _district = _council = _ward = _village = null;
      _districts.clear();
      _councils.clear();
      _wards.clear();
      _villages.clear();
      _locationLoadError = null;
      _loadingLocationLevel = value == null ? null : 'DISTRICT';
    });
    if (value == null) return;
    try {
      final values = await ref
          .read(stockScheduleRepositoryProvider)
          .getLocations('DISTRICT', regionId: value.id);
      if (mounted) {
        setState(() {
          _districts.addAll(values);
          _loadingLocationLevel = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingLocationLevel = null;
          _locationLoadError = 'Could not load districts. Please retry.';
        });
      }
    }
  }

  Future<void> _selectDistrict(StockScheduleLocation? value) async {
    setState(() {
      _district = value;
      _council = _ward = _village = null;
      _councils.clear();
      _wards.clear();
      _villages.clear();
      _locationLoadError = null;
      _loadingLocationLevel = value == null ? null : 'COUNCIL';
    });
    if (value == null) return;
    try {
      final values = await ref
          .read(stockScheduleRepositoryProvider)
          .getLocations('COUNCIL', districtId: value.id);
      if (mounted) {
        setState(() {
          _councils.addAll(values);
          _loadingLocationLevel = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingLocationLevel = null;
          _locationLoadError = 'Could not load councils. Please retry.';
        });
      }
    }
  }

  Future<void> _selectCouncil(StockScheduleLocation? value) async {
    setState(() {
      _council = value;
      _ward = _village = null;
      _wards.clear();
      _villages.clear();
      _locationLoadError = null;
      _loadingLocationLevel = value == null ? null : 'WARD';
    });
    if (value == null) return;
    try {
      final values = await ref
          .read(stockScheduleRepositoryProvider)
          .getLocations('WARD', councilId: value.id);
      if (mounted) {
        setState(() {
          _wards.addAll(values);
          _loadingLocationLevel = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingLocationLevel = null;
          _locationLoadError = 'Could not load wards. Please retry.';
        });
      }
    }
  }

  Future<void> _selectWard(StockScheduleLocation? value) async {
    setState(() {
      _ward = value;
      _village = null;
      _villages.clear();
      _locationLoadError = null;
      _loadingLocationLevel = value == null ? null : 'VILLAGE';
    });
    if (value == null) return;
    try {
      final values = await ref
          .read(stockScheduleRepositoryProvider)
          .getLocations('VILLAGE', wardId: value.id);
      if (mounted) {
        setState(() {
          _villages.addAll(values);
          _loadingLocationLevel = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingLocationLevel = null;
          _locationLoadError = 'Could not load villages. Please retry.';
        });
      }
    }
  }

  void _clearLocation() {
    _region = _district = _council = _ward = _village = null;
    _districts.clear();
    _councils.clear();
    _wards.clear();
    _villages.clear();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _plannedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _plannedDate = picked);
    }
  }

  void _addOrUpdateEntry() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_village == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select location down to village')),
      );
      return;
    }
    final entry = ref
        .read(stockScheduleProvider.notifier)
        .createDraft(
          plannedDate: _plannedDate,
          location: _locationLabel,
          locationId: _village!.id,
          regionId: _region!.id,
          districtId: _district!.id,
          councilId: _council!.id,
          wardId: _ward!.id,
          villageId: _village!.id,
          plannedGrowers: int.tryParse(_growersController.text) ?? 1,
        );

    setState(() {
      if (_editingIndex == null) {
        _queue.add(entry);
      } else {
        _queue[_editingIndex!] = entry;
        _editingIndex = null;
      }
      _growersController.clear();
      _clearLocation();
    });
  }

  void _editEntry(int index) {
    final entry = _queue[index];
    setState(() {
      _editingIndex = index;
      _plannedDate = entry.plannedDate;
      _growersController.text = entry.plannedGrowers.toString();
    });
  }

  void _removeEntry(int index) {
    setState(() {
      _queue.removeAt(index);
      if (_editingIndex == index) _editingIndex = null;
    });
  }

  Future<void> _submitSchedules() async {
    setState(() => _submitting = true);
    try {
      await ref.read(stockScheduleProvider.notifier).submitSchedules(_queue);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _queue.length == 1
                ? 'Schedule submitted'
                : '${_queue.length} schedules submitted',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to submit schedule. Please retry.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _OnlineNotice extends StatelessWidget {
  const _OnlineNotice({required this.hasInternet});

  final bool hasInternet;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: (hasInternet ? AppColors.success : AppColors.warning).withValues(
          alpha: 0.08,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (hasInternet ? AppColors.success : AppColors.warning)
              .withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          Icon(
            hasInternet ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            color: hasInternet ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              hasInternet
                  ? 'Schedules are submitted online. Queue one or more entries, then submit.'
                  : 'Planning requires internet. Crop tracing still works offline.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleStepCard extends StatelessWidget {
  const _ScheduleStepCard({
    required this.number,
    required this.title,
    required this.icon,
    required this.child,
  });

  final String number;
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  number,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 7),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _DateSelector extends StatelessWidget {
  const _DateSelector({required this.date, required this.onTap});
  final DateTime date;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_outlined, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              formatScheduleDate(date),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          const Icon(Icons.expand_more_rounded, color: AppTheme.textHint),
        ],
      ),
    ),
  );
}

class _QueuedScheduleTile extends StatelessWidget {
  const _QueuedScheduleTile({
    required this.index,
    required this.entry,
    required this.onEdit,
    required this.onRemove,
  });

  final int index;
  final StockScheduleEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${formatScheduleDate(entry.plannedDate)} - ${entry.plannedGrowers} planned growers',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

class _LocationLoading extends StatelessWidget {
  const _LocationLoading({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300, width: 1),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Text(
            message,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationDropdown extends StatelessWidget {
  const _LocationDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final StockScheduleLocation? value;
  final List<StockScheduleLocation> options;
  final ValueChanged<StockScheduleLocation?> onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<StockScheduleLocation>(
        key: ValueKey('$label-${value?.id ?? 'empty'}-${options.length}'),
        initialValue: value,
        isExpanded: true,
        icon: const Icon(Icons.keyboard_arrow_down_rounded),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey.shade700, fontSize: 16),
          floatingLabelStyle: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 16,
          ),
          hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 16),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 16,
          ),
          border: border,
          enabledBorder: border,
          disabledBorder: border,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppTheme.primary, width: 1),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.red, width: 1),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.red, width: 1),
          ),
        ),
        hint: Text('Select $label'),
        items: options
            .map(
              (item) => DropdownMenuItem(
                value: item,
                child: Text(item.name, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: onChanged,
        validator: (_) =>
            label == 'Village' && value == null ? 'Village is required' : null,
      ),
    );
  }
}

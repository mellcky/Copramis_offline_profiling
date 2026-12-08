import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_local_repository.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/views/widgets/registration_stepper/reference_option.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';
import 'package:copramis_tool/app/shared/widgets/forms/shake_widget.dart';
import 'package:material_ui/material_ui.dart';

/// A local-only search picker for the operation's cached AMCOS catalogue.
class LocalAmcosPicker extends StatelessWidget {
  const LocalAmcosPicker({
    super.key,
    required this.operationId,
    required this.options,
    required this.selectedId,
    required this.onSelected,
    this.errorText,
  });

  final String operationId;
  final List<RegistrationReferenceOption> options;
  final String? selectedId;
  final ValueChanged<String?> onSelected;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final selected = options.where((item) => item.id == selectedId);
    final label = selected.isEmpty ? null : selected.first.label;
    return ShakeWidget(
      errorText: errorText,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final value = await showCustomBottomSheet<String>(
            context: context,
            fixedHeight: MediaQuery.sizeOf(context).height * .9,
            child: _LocalAmcosPickerSheet(operationId: operationId),
          );
          if (value != null) onSelected(value);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Primary AMCOS',
            hintText: 'Search cached AMCOS',
            filled: true,
            fillColor: Colors.white,
            suffixIcon: const Icon(Icons.search_rounded),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: errorText == null ? Colors.grey : Colors.red,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: errorText == null ? Colors.grey : Colors.red,
              ),
            ),
            errorText: errorText,
          ),
          child: Text(label ?? 'Select AMCOS'),
        ),
      ),
    );
  }
}

class _LocalAmcosPickerSheet extends StatefulWidget {
  const _LocalAmcosPickerSheet({required this.operationId});
  final String operationId;

  @override
  State<_LocalAmcosPickerSheet> createState() => _LocalAmcosPickerSheetState();
}

class _LocalAmcosPickerSheetState extends State<_LocalAmcosPickerSheet> {
  final _repository = CertificationV2LocalRepository();
  final _controller = TextEditingController();
  List<Map<String, dynamic>> _results = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String value) async {
    setState(() => _loading = true);
    final results = await _repository.searchAmcos(
      operationId: widget.operationId,
      query: value,
    );
    if (mounted) {
      setState(() {
        _results = results;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Select AMCOS',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Search name or certificate number',
              prefixIcon: const Icon(Icons.search_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 320,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                ? const Center(child: Text('No cached AMCOS found.'))
                : ListView.separated(
                    itemCount: _results.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final item = _results[index];
                      return ListTile(
                        title: Text('${item['name'] ?? ''}'),
                        subtitle: item['certificateNumber'] == null
                            ? null
                            : Text('${item['certificateNumber']}'),
                        onTap: () => Navigator.pop(context, '${item['id']}'),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}

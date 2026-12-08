import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/themes/app_colors.dart';
import '../../models/stock_models.dart';
import '../../providers/stock_traceability_providers.dart';
import 'stock_submission_details_components.dart';

class StockSubmissionDetailsSheet extends ConsumerStatefulWidget {
  const StockSubmissionDetailsSheet({super.key, required this.item});
  final StockSubmissionSummary item;

  @override
  ConsumerState<StockSubmissionDetailsSheet> createState() =>
      _StockSubmissionDetailsSheetState();
}

class _StockSubmissionDetailsSheetState
    extends ConsumerState<StockSubmissionDetailsSheet> {
  late final Future<Map<String, dynamic>> _payload;

  @override
  void initState() {
    super.initState();
    _payload = ref
        .read(localStockTraceabilityRepoProvider)
        .buildPayloadForSubmission(widget.item.id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _payload,
    builder: (context, snapshot) {
      if (snapshot.hasError) return const _DetailsError();
      if (!snapshot.hasData) {
        return const SizedBox(
          height: 280,
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return _Details(item: widget.item, payload: snapshot.data!);
    },
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.item, required this.payload});
  final StockSubmissionSummary item;
  final Map<String, dynamic> payload;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .82,
    ),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Center(
          //   child: Container(
          //     width: 38,
          //     height: 4,
          //     decoration: BoxDecoration(
          //       color: AppColors.border,
          //       borderRadius: BorderRadius.circular(10),
          //     ),
          //   ),
          // ),
          // const SizedBox(height: 18),
          StockDetailsHeader(item: item),
          const SizedBox(height: 18),
          StockDetailsFacts(item: item),
          if (_hasText(item.notes))
            _card(
              StockDetailsSectionCard(
                title: 'Notes',
                icon: Icons.notes_outlined,
                child: Text(item.notes!, style: stockDetailsBodyStyle),
              ),
            ),
          if (_activities.isNotEmpty)
            _card(
              StockDetailsSectionCard(
                title: 'Activities',
                icon: Icons.checklist_outlined,
                child: Text(
                  '${_activities.length} operation method${_activities.length == 1 ? '' : 's'} recorded',
                  style: stockDetailsBodyStyle,
                ),
              ),
            ),
          ..._forms(),
          if (_hasText(item.errorMessage))
            _card(
              StockDetailsSectionCard(
                title: 'Sync issue',
                icon: Icons.error_outline,
                color: AppColors.destructive,
                child: Text(
                  item.errorMessage!,
                  style: stockDetailsBodyStyle.copyWith(
                    color: AppColors.destructive,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  List<dynamic> get _activities => payload['activities'] as List? ?? const [];
  Widget _card(Widget child) =>
      Padding(padding: const EdgeInsets.only(top: 18), child: child);

  List<Widget> _forms() {
    final forms = payload['forms'] as List? ?? const [];
    return forms.whereType<Map>().map((form) {
      final data = form['formData'] is Map ? form['formData'] as Map : const {};
      final rows = data.entries
          .where((entry) => _hasText(entry.value?.toString()))
          .toList();
      if (rows.isEmpty) return const SizedBox.shrink();
      return _card(
        StockDetailsSectionCard(
          title: 'Form ${form['formNo'] ?? ''}',
          icon: Icons.assignment_outlined,
          child: Column(
            children: [
              for (var index = 0; index < rows.length; index++) ...[
                StockDetailsAnswerRow(
                  label: _label(rows[index].key),
                  value: rows[index].value.toString(),
                ),
                if (index < rows.length - 1)
                  const Divider(height: 20, color: AppColors.border),
              ],
            ],
          ),
        ),
      );
    }).toList();
  }

  bool _hasText(String? value) => value?.trim().isNotEmpty == true;
  String _label(Object value) => value
      .toString()
      .replaceAllMapped(
        RegExp(r'([a-z])([A-Z])'),
        (match) => '${match[1]} ${match[2]}',
      )
      .replaceFirstMapped(RegExp(r'^.'), (match) => match[0]!.toUpperCase());
}

class _DetailsError extends StatelessWidget {
  const _DetailsError();
  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 220,
    child: Center(child: Text('Event details are unavailable.')),
  );
}

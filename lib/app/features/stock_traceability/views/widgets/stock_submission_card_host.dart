import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/database/database_constants.dart';
import '../../../../shared/widgets/modals/confirmation_dialog.dart';
import '../../../../shared/widgets/modals/modal_sheet.dart';
import '../../models/stock_models.dart';
import '../../providers/stock_traceability_providers.dart';
import '../pages/stock_add_event_page.dart';
import 'stock_submission_card.dart';

class StockSubmissionCardHost extends ConsumerWidget {
  const StockSubmissionCardHost({super.key, required this.item});
  final StockSubmissionSummary item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editable =
        item.syncStatus == SyncStatus.draft ||
        item.syncStatus == SyncStatus.pending ||
        item.syncStatus == SyncStatus.error;
    return StockSubmissionCard(
      item: item,
      onEdit: editable ? () => _edit(context, ref) : null,
      onDiscard: item.syncStatus == SyncStatus.draft
          ? () => _discard(context, ref)
          : null,
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final event = await ref.read(stockEventProvider(item.eventTypeId).future);
    if (!context.mounted) return;
    if (event == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This event configuration is unavailable.'),
        ),
      );
      return;
    }
    showCustomBottomSheet(
      context: context,
      fixedHeight: MediaQuery.of(context).size.height * 0.96,
      child: StockAddEventPage(event: event, editId: item.id),
    );
  }

  Future<void> _discard(BuildContext context, WidgetRef ref) async {
    final approved = await showConfirmationDialog(
      context: context,
      title: 'Discard draft?',
      message: 'This saved draft will be permanently removed from this device.',
      confirmLabel: 'Discard',
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!approved) return;
    await ref.read(stockSubmissionEditorRepoProvider).discardDraft(item.id);
    _refresh(ref);
  }

  void _refresh(WidgetRef ref) {
    ref.invalidate(stockSubmissionsForEventProvider(item.eventTypeId));
    ref.invalidate(stockRecentSubmissionsProvider);
    ref.invalidate(stockCountsProvider);
    ref.invalidate(stockEventsByCategoryProvider(item.category));
  }
}

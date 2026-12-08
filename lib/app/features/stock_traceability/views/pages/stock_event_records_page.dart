import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';
import '../../../../shared/widgets/modals/modal_sheet.dart';
import '../pages/stock_add_event_page.dart';
import '../../models/stock_models.dart';
import '../../providers/stock_traceability_providers.dart';
import '../widgets/stock_submission_card_host.dart';

class StockEventRecordsPage extends ConsumerWidget {
  const StockEventRecordsPage({super.key, required this.event});

  final StockEventType event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissionsAsync = ref.watch(
      stockSubmissionsForEventProvider(event.id),
    );

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(
        title: Text(
          event.eventName,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Event info',
            icon: const Icon(Icons.info_outline_rounded),
            color: AppTheme.textSecondary,
            onPressed: () => _showEventInfo(context, event),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // _EventHeader(event: event),
            Expanded(
              child: submissionsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _EmptyRecords(
                  title: 'Could not load records',
                  message: error.toString(),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const _EmptyRecords(
                      title: 'No records yet',
                      message:
                          'Add the first offline record for this stock event.',
                    );
                  }
                  return ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 96),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      return StockSubmissionCardHost(item: items[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Event',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        onPressed: () => _showAddEventSheet(context, event),
      ),
    );
  }

  void _showEventInfo(BuildContext context, StockEventType event) {
    showCustomBottomSheet(
      context: context,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.event_note_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    event.eventName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _InfoRow(label: 'Category', value: _humanize(event.category)),
            const SizedBox(height: 8),
            _InfoRow(label: 'Event Code', value: event.eventCode),
            const SizedBox(height: 14),
            Text(
              event.description?.trim().isNotEmpty == true
                  ? event.description!.trim()
                  : 'No description available for this event.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddEventSheet(BuildContext context, StockEventType event) {
    showCustomBottomSheet(
      context: context,
      fixedHeight: MediaQuery.of(context).size.height * 0.96,
      child: StockAddEventPage(event: event),
    );
  }

  String _humanize(String value) {
    return value
        .split('_')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }
}

// class _EventHeader extends StatelessWidget {
//   const _EventHeader({required this.event});

//   final StockEventType event;

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin: const EdgeInsets.fromLTRB(20, 8, 20, 12),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: AppColors.primary.withValues(alpha: 0.07),
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 10,
//                   vertical: 5,
//                 ),
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Text(
//                   _humanize(event.category),
//                   style: const TextStyle(
//                     fontSize: 11.5,
//                     fontWeight: FontWeight.w800,
//                     color: AppColors.primary,
//                   ),
//                 ),
//               ),
//               const Spacer(),
//               Text(
//                 '${event.activityCount} activities',
//                 style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   String _humanize(String value) {
//     return value
//         .split('_')
//         .map(
//           (part) => part.isEmpty
//               ? part
//               : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
//         )
//         .join(' ');
//   }
// }

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyRecords extends StatelessWidget {
  const _EmptyRecords({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 56,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:copramis_tool/app/features/dashboard/views/widgets/certification_draft_details_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final status in [
    'UPLOAD_BLOCKED',
    'AWAITING_CONFIRMATION',
    'READY_TO_SYNC',
  ]) {
    testWidgets('View Details references for $status', (tester) async {
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = call.arguments['text'];
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CertificationDraftDetailsSheet(
              canEdit: false,
              draft: {
                'status': status,
                'registration_type': 'PRODUCER',
                'client_batch_id': 'batch-1',
                'client_item_id': 'item-2',
                'error_detail': status == 'UPLOAD_BLOCKED'
                    ? 'Upload blocked. Ask support to verify the original upload before trying again.'
                    : 'private message',
                'payload': <String, dynamic>{},
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final message = status == 'UPLOAD_BLOCKED'
          ? find.textContaining('select Retry upload')
          : find.text('private message');
      if (status == 'UPLOAD_BLOCKED') {
        expect(message, findsOneWidget);
        expect(find.textContaining('Ask support'), findsNothing);
      }
      final button = find.text('Copy references');
      if (status == 'READY_TO_SYNC') {
        expect(button, findsNothing);
        return;
      }
      expect(
        tester.getTopLeft(find.text('Upload reference (clientBatchId)')).dy,
        greaterThan(tester.getBottomLeft(message).dy),
      );
      expect(find.text('Application reference (clientItemId)'), findsOneWidget);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      expect(copied, 'clientBatchId: batch-1\nclientItemId: item-2');
      expect(find.text('Copied'), findsOneWidget);
    });
  }
}

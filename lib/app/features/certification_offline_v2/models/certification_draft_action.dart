// Older versions saved this text as the only indication of a missing receipt.
const legacyUploadBlockMessage =
    'Upload blocked. Ask support to verify the original upload before trying again.';
const retryBlockedUploadMessage =
    'Open the registration menu and select Retry upload. The app will check the original reference before resending the saved batch.';

/// Network actions offered by an application's three-dot menu.
/// Editing a rejected registration remains a separate form action.
String? certificationDraftSyncActionLabel(String status) => switch (status) {
  'READY_TO_SYNC' => 'Upload',
  'RETRY' || 'UPLOAD_BLOCKED' => 'Retry upload',
  'AWAITING_CONFIRMATION' => 'Retry confirmation',
  'PENDING' ||
  'CLASSIFIED' ||
  'WAITING_FOR_ACCOUNT' ||
  'FAILED' => 'Check status',
  _ => null,
};

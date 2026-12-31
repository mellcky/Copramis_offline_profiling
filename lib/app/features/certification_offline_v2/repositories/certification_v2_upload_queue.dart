import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/certification_draft_action.dart';

import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_local_repository.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_upload_repository.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/providers/certification_v2_state.dart';
import 'package:uuid/uuid.dart';

import 'certification_v2_sync_lock.dart';

enum _RetryPolicy { checkReceipt, cardOnly, blocked }

class CertificationV2UploadQueue {
  static const _maxBatchItems = 10;
  static const _retryIncomplete =
      'Receipt check incomplete. Select Retry upload when connected. Nothing was resent.';
  static const _receiptPending =
      'Your registration is saved on this device. We could not confirm the upload. '
      'Press Push Data when your connection is stable.';

  CertificationV2UploadQueue({
    CertificationV2LocalRepository? local,
    CertificationV2UploadRepository? upload,
    this.pollAttempts = 15,
    this.pollInterval = const Duration(seconds: 2),
    this.receiptRetryInterval = const Duration(seconds: 2),
    this.maxBatchBytes = 1024 * 1024,
  }) : _local = local ?? CertificationV2LocalRepository(),
       _upload = upload ?? CertificationV2UploadRepository();

  final CertificationV2LocalRepository _local;
  final CertificationV2UploadRepository _upload;
  final int pollAttempts;
  final Duration pollInterval;
  final Duration receiptRetryInterval;
  final int maxBatchBytes;

  Future<T> _exclusive<T>(Future<T> Function() action) {
    final workspace = _local.activeWorkspaceId;
    return CertificationV2SyncLock.run(() {
      if (workspace != _local.activeWorkspaceId) {
        throw StateError('Account changed before upload');
      }
      return action();
    });
  }

  Future<CertificationV2QueueResult> pushReadyDrafts({
    required String operationId,
  }) => _exclusive(() => _push(operationId));

  /// On startup, check uncertain receipts without resending or uploading drafts.
  Future<void> recoverOutstandingReceipts() => _exclusive(() async {
    final pending = await _local.pendingUploads();
    final operations = pending
        .where(
          (row) => row['batch_id'] == null && row['status'] == 'UNCONFIRMED',
        )
        .map((row) => row['operation_id'])
        .whereType<String>()
        .toSet();
    for (final operation in operations) {
      await _push(operation, recoveryOnly: true);
    }
  });

  /// A card action is scoped to this draft (or its original immutable batch).
  /// Re-read under the shared lock so stale menus cannot replay a synced item.
  Future<CertificationV2QueueResult> runDraftAction({
    required String operationId,
    required String clientItemId,
  }) => _exclusive(() async {
    final drafts = await _local.loadDrafts(operationId: operationId);
    final matches = drafts.where(
      (draft) => draft['client_item_id'] == clientItemId,
    );
    if (matches.isEmpty) {
      return const CertificationV2QueueResult(
        message: 'This application is no longer on this device.',
      );
    }
    final status = '${matches.first['status']}';
    if (status == 'APPLIED' || status == 'NEEDS_REVIEW') {
      return const CertificationV2QueueResult(
        message: 'This application is already synced.',
      );
    }
    if (certificationDraftSyncActionLabel(status) == null) {
      return const CertificationV2QueueResult(
        message:
            'Open this application to complete or correct it before uploading.',
      );
    }
    final saved = await _local.uploadForDraft(
      operationId: operationId,
      clientItemId: clientItemId,
    );
    final batchId = saved?['batch_id']?.toString();
    if (batchId != null && batchId.isNotEmpty && status != 'READY_TO_SYNC') {
      try {
        final response = await _upload.status(batchId);
        await _storeResponse(saved!, response);
        return const CertificationV2QueueResult(
          message: 'Server status refreshed.',
        );
      } catch (error) {
        await _refreshMessage(saved!, _saved(saved), error);
        return const CertificationV2QueueResult(
          failed: 1,
          message: 'Could not refresh status. Open View details for the issue.',
        );
      }
    }
    return _push(operationId, clientItemId: clientItemId);
  });

  Future<CertificationV2QueueResult> _push(
    String operationId, {
    String? clientItemId,
    bool recoveryOnly = false,
  }) async {
    var submitted = 0;
    var failed = 0;
    var blocked = 0;
    var corrections = 0;
    var checked = 0;
    String? message;
    final attemptedIds = <String>{};
    final checkedBatches = <String>{};
    var signInRequired = false;
    final workspace = _local.activeWorkspaceId;
    void checkWorkspace() {
      if (_local.activeWorkspaceId != workspace) {
        throw StateError('Account changed during upload');
      }
    }

    final candidates = recoveryOnly
        ? <Map<String, dynamic>>[]
        : await _local.pushableDrafts(operationId: operationId);
    final byId = {for (final row in candidates) row['client_item_id']: row};

    if (clientItemId == null && !recoveryOnly) {
      for (final draft in candidates) {
        if (signInRequired) break;
        if (const [
          'READY_TO_SYNC',
          'REJECTED',
          'NEEDS_CORRECTION',
        ].contains(draft['status'])) {
          continue;
        }
        final saved = await _local.uploadForDraft(
          operationId: operationId,
          clientItemId: draft['client_item_id'] as String,
        );
        if (saved == null) continue;
        final batchId = saved['batch_id']?.toString();
        if (batchId == null ||
            batchId.isEmpty ||
            !checkedBatches.add(batchId)) {
          continue;
        }
        final envelope = _saved(saved);
        final savedItems =
            (envelope['_request'] as Map?)?['items'] ?? envelope['items'];
        final relatedIds = (savedItems as List? ?? const [])
            .whereType<Map>()
            .map((item) => item['clientItemId'])
            .toSet();
        final related = candidates
            .where(
              (item) =>
                  !const [
                    'READY_TO_SYNC',
                    'REJECTED',
                    'NEEDS_CORRECTION',
                  ].contains(item['status']) &&
                  (item['client_batch_id'] == saved['client_batch_id'] ||
                      relatedIds.contains(item['client_item_id']) ||
                      item['client_item_id'] == draft['client_item_id']),
            )
            .toList();
        attemptedIds.addAll(
          related.map((item) => item['client_item_id'] as String),
        );
        try {
          final response = await _upload.status(batchId);
          await _storeResponse(saved, response);
          checked += related.length;
        } catch (error) {
          checkWorkspace();
          signInRequired =
              error is CertificationV2UploadException &&
              error.statusCode == 401;
          await _refreshMessage(saved, _saved(saved), error);
          failed += related.length;
        }
      }
    }

    Future<void> send(Map<String, dynamic> saved) async {
      checkWorkspace();
      final request = _saved(saved)['_request'] as Map?;
      if (request == null) return;
      final count = (request['items'] as List).length;
      attemptedIds.addAll(
        (request['items'] as List).whereType<Map>().map(
          (item) => '${item['clientItemId']}',
        ),
      );
      try {
        await _sendSaved(saved, workspace);
        submitted += count;
      } on CertificationV2UploadException catch (error) {
        checkWorkspace();
        final detail =
            _safeMessage(error.body) ??
            'Upload request returned HTTP ${error.statusCode}.';
        if (error.statusCode == 400) {
          corrections += count;
          await _setRequestStatus(saved, 'NEEDS_CORRECTION', detail);
          await _save(saved, 'LOCAL_REJECTED');
        } else if (error.statusCode == 409 ||
            error.statusCode == 401 ||
            error.statusCode == 403) {
          blocked += count;
          message ??= detail;
          // Preserve this request for a deliberate retry after access or
          // operation restrictions are resolved. Do not create a new batch.
          signInRequired = error.statusCode == 401;
          await _save(saved, 'UPLOAD_BLOCKED', {
            '_blockedHttpStatus': error.statusCode,
            '_blockDetail': detail,
          });
          await _setRequestStatus(saved, 'UPLOAD_BLOCKED', detail);
        } else {
          failed += count;
          await _setRequestStatus(
            saved,
            'AWAITING_CONFIRMATION',
            'Receipt could not be confirmed. Press Push Data to check using '
                'the same upload reference. $detail',
          );
        }
      } on DatabaseException {
        rethrow;
      } on FileSystemException {
        rethrow;
      } catch (error) {
        checkWorkspace();
        failed += count;
        await _setRequestStatus(
          saved,
          'AWAITING_CONFIRMATION',
          _receiptPending,
        );
      }
    }

    // Recover only this operation's uncertain requests. Background checks never
    // replay POSTs; accepted batches are always checked by their server ID.
    final pending = await _local.pendingUploads(operationId: operationId);
    // Before schema 15 the draft did not store its batch ID. Only infer a
    // link when one outstanding request contains the item and the saved
    // history also identifies that same attempt.
    final unbound = <String, int>{};
    if (!recoveryOnly &&
        candidates.any(
          (row) =>
              row['client_batch_id'] == null &&
              row['status'] != 'READY_TO_SYNC',
        )) {
      for (final batch in pending) {
        final body = _saved(batch)['_request'] as Map?;
        for (final item
            in (body?['items'] as List? ?? const []).whereType<Map>()) {
          final id = item['clientItemId'];
          if (id is String && byId[id]?['client_batch_id'] == null) {
            unbound[id] = (unbound[id] ?? 0) + 1;
          }
        }
      }
    }
    for (final saved in pending) {
      if (signInRequired) break;
      final envelope = _saved(saved);
      final original = envelope['_request'] as Map?;
      final requestItems = original?['items'] as List? ?? const [];
      if (requestItems.isEmpty ||
          saved['client_batch_id'] == null ||
          saved['client_batch_id'].toString().isEmpty) {
        continue;
      }
      if (saved['operation_id'] == operationId &&
          saved['batch_id'] == null &&
          (!recoveryOnly || saved['status'] == 'UNCONFIRMED') &&
          (clientItemId == null ||
              requestItems.whereType<Map>().any(
                (item) => item['clientItemId'] == clientItemId,
              ))) {
        if (!recoveryOnly) {
          var current = true;
          final ids = <String>{};
          for (final item in requestItems) {
            final id = item is Map ? item['clientItemId'] : null;
            if (id is! String || id.trim().isEmpty || !ids.add(id)) {
              current = false;
              break;
            }
            final row = byId[id];
            if (row == null || row['status'] == 'READY_TO_SYNC') {
              current = false;
              break;
            }
            var ref = row['client_batch_id'];
            if (ref == null && unbound[id] == 1) {
              final match = await _local.uploadForDraft(
                operationId: operationId,
                clientItemId: id,
              );
              ref = match?['client_batch_id'];
            }
            if (ref != saved['client_batch_id']) {
              current = false;
              break;
            }
          }
          if (!current) continue;
        }
        // Resolve uncertain receipt before replaying the potentially large POST.
        attemptedIds.addAll(
          requestItems.whereType<Map>().map(
            (item) => '${item['clientItemId']}',
          ),
        );
        checkWorkspace();
        final wasBlocked = saved['status'] == 'UPLOAD_BLOCKED';
        final policy = wasBlocked
            ? await _blockedRetryPolicy(saved, envelope, [
                for (final item in requestItems) byId[item['clientItemId']]!,
              ])
            : _RetryPolicy.checkReceipt;
        final manualOnly = policy == _RetryPolicy.cardOnly;
        final canRetry =
            policy == _RetryPolicy.checkReceipt ||
            (manualOnly && clientItemId != null);
        try {
          Map<String, dynamic>? receipt;
          var misses = 0;
          // The dashboard will check again later. Only manual retries
          // should hold the queue while collecting three confirmed misses.
          final attempts = recoveryOnly ? 1 : 5;
          for (var attempt = 0; attempt < attempts; attempt++) {
            Duration? serverDelay;
            try {
              checkWorkspace();
              receipt = await _upload.lookupByClientBatchId(
                saved['client_batch_id'] as String,
                operationId: saved['operation_id'] as String?,
              );
              checkWorkspace();
              if (receipt != null) break;
              if (++misses == 3) break;
            } on CertificationV2UploadException catch (error) {
              if (error.statusCode != 429 && error.statusCode < 500) rethrow;
              if (attempt == attempts - 1) rethrow;
              final retryAfter = error.retryAfter;
              if (retryAfter != null) {
                final seconds = int.tryParse(retryAfter);
                if (seconds != null && seconds >= 0) {
                  serverDelay = Duration(seconds: seconds);
                } else {
                  try {
                    final delay = HttpDate.parse(retryAfter)
                        .difference(DateTime.now().toUtc());
                    if (!delay.isNegative) serverDelay = delay;
                  } on FormatException {
                    /* Ignore invalid Retry-After values. */
                  }
                }
              }
            } on SocketException {
              if (attempt == attempts - 1) rethrow;
            } on http.ClientException {
              if (attempt == attempts - 1) rethrow;
            } on TimeoutException {
              if (attempt == attempts - 1) rethrow;
            }
            if (attempt < attempts - 1) {
              final base = receiptRetryInterval * (1 << min(attempt, 2));
              final jitter = Duration(
                milliseconds: base.inMilliseconds == 0
                    ? 0
                    : Random().nextInt(base.inMilliseconds ~/ 4 + 1),
              );
              final delay = base + jitter;
              await Future<void>.delayed(
                serverDelay != null && serverDelay > delay
                    ? serverDelay
                    : delay,
              );
            }
          }
          if (receipt == null) {
            if (recoveryOnly) continue;
            if (misses < 3) {
              failed += requestItems.length;
              if (manualOnly) {
                message ??= _retryIncomplete;
                continue;
              }
              await _setRequestStatus(
                saved,
                'AWAITING_CONFIRMATION',
                _receiptPending,
              );
              message ??= _receiptPending;
              continue;
            }
            final replayable =
                original?['clientBatchId'] == saved['client_batch_id'] &&
                original?['operationId'] == operationId &&
                const [
                  'PRODUCER',
                  'WAREHOUSE_OWNER',
                ].contains(envelope['_registrationType']) &&
                requestItems.every((item) {
                  final draft = byId[item['clientItemId']];
                  return draft != null &&
                      draft['registration_type'] ==
                          envelope['_registrationType'] &&
                      const [
                        'RETRY',
                        'AWAITING_CONFIRMATION',
                        'UPLOAD_BLOCKED',
                      ].contains(draft['status']) &&
                      (draft['client_batch_id'] == null ||
                          draft['client_batch_id'] == saved['client_batch_id']);
                });
            if (!recoveryOnly &&
                replayable &&
                (saved['status'] == 'UNCONFIRMED' ||
                    (wasBlocked && canRetry))) {
              if (wasBlocked) {
                // Recheck every draft after the network waits, then reserve
                // the same request before sending so a crash is recoverable.
                checkWorkspace();
                final reserved = await _local.reserveBlockedRetry(
                  operationId: operationId,
                  clientBatchId: saved['client_batch_id'] as String,
                  expectedUploadId: manualOnly ? saved['id'] as int : null,
                  drafts: [
                    for (final item in requestItems)
                      byId[item['clientItemId']]!,
                  ],
                );
                if (!reserved) {
                  blocked += requestItems.length;
                  message ??=
                      'This upload changed. Refresh the registration before retrying.';
                  continue;
                }
              }
              await send(saved);
            } else if (!recoveryOnly) {
              blocked += requestItems.length;
              final reason = manualOnly && replayable
                  ? retryBlockedUploadMessage
                  : envelope['_blockDetail']?.toString() ??
                        legacyUploadBlockMessage;
              if (replayable) {
                await _setRequestStatus(saved, 'UPLOAD_BLOCKED', reason);
              }
              message ??= reason;
            }
          } else {
            final batchId = _verifiedBatchId(saved, receipt);
            await _local.recordUploadReceipt(
              clientBatchId: saved['client_batch_id'] as String,
              batchId: batchId,
              status: 'RECEIVED',
            );
            await _storeResponse({...saved, 'batch_id': batchId}, receipt);
            if (!recoveryOnly) {
              await _poll({...saved, 'batch_id': batchId}, receipt);
            }
            checked += requestItems.length;
          }
        } on DatabaseException {
          rethrow;
        } on FileSystemException {
          rethrow;
        } on CertificationV2UploadException catch (error) {
          checkWorkspace();
          signInRequired = error.statusCode == 401;
          final temporary = error.statusCode == 429 || error.statusCode >= 500;
          if (recoveryOnly && temporary) continue;
          if (temporary) {
            failed += requestItems.length;
          } else {
            blocked += requestItems.length;
          }
          final detail = temporary
              ? (manualOnly ? _retryIncomplete : _receiptPending)
              : _safeMessage(error.body) ??
                    'Could not verify the receipt (HTTP ${error.statusCode}). Open View details or contact support.';
          // The next push reads the upload row. A draft label on its own
          // cannot prevent a replay after an ambiguous or forbidden lookup.
          final denied = error.statusCode == 403 || error.statusCode == 409;
          if (denied) {
            await _save(saved, 'UPLOAD_BLOCKED', {
              '_blockedHttpStatus': error.statusCode,
              '_blockDetail': detail,
            });
          }
          if (!manualOnly || denied) {
            await _setRequestStatus(
              saved,
              temporary ? 'AWAITING_CONFIRMATION' : 'UPLOAD_BLOCKED',
              detail,
            );
          }
          message ??= detail;
        } catch (error) {
          checkWorkspace();
          if (recoveryOnly) continue;
          failed += requestItems.length;
          if (manualOnly) {
            message ??= _retryIncomplete;
            continue;
          }
          await _setRequestStatus(
            saved,
            'AWAITING_CONFIRMATION',
            _receiptPending,
          );
          message ??= _receiptPending;
        }
      }
    }
    if (recoveryOnly) {
      return CertificationV2QueueResult(
        checked: checked,
        failed: failed,
        blocked: blocked,
      );
    }
    final groups = <String, List<Map<String, dynamic>>>{};
    List<Map<String, dynamic>>? history;
    for (final draft in candidates) {
      if (signInRequired) break;
      if (clientItemId != null && draft['client_item_id'] != clientItemId) {
        continue;
      }
      if (attemptedIds.contains(draft['client_item_id'])) continue;
      if (draft['status'] != 'READY_TO_SYNC') {
        if (history == null) {
          try {
            history = await _upload.uploadHistory(operationId);
          } on Exception catch (error) {
            signInRequired =
                error is CertificationV2UploadException &&
                error.statusCode == 401;
            history = [];
          }
        }
        checkWorkspace();
        if (await _restoreHistoryMatch(draft, history)) {
          checked++;
          continue;
        }
        blocked++;
        message ??= 'Could not verify the original upload. Ask support before uploading again.';
        await _local.updateDraftMessage(
          draft['client_item_id'] as String,
          'The saved upload reference could not be found. Ask support to check the server record before uploading again.',
        );
        continue;
      }
      final payload = draft['payload'] as Map<String, dynamic>;
      final party = payload['party'];
      if (clientItemId != null &&
          draft['registration_type'] == 'WAREHOUSE_OWNER' &&
          party is Map &&
          (party['tinNumber']?.toString().trim() ?? '').isEmpty) {
        await _local.updateDraftStatus(
          draft['client_item_id'] as String,
          'NEEDS_CORRECTION',
          errorDetail: 'Add the TIN number to the warehouse owner profile.',
        );
        corrections++;
        continue;
      }
      groups.putIfAbsent('${draft['registration_type']}', () => []).add(draft);
    }
    for (final drafts in groups.values) {
      final batches = <List<Map<String, dynamic>>>[];
      var current = <Map<String, dynamic>>[];
      var size = utf8
          .encode(
            jsonEncode({
              'clientBatchId': '00000000-0000-0000-0000-000000000000',
              'operationId': operationId,
              'items': [],
            }),
          )
          .length;
      for (final draft in drafts) {
        final item = {
          ...(draft['payload'] as Map<String, dynamic>),
          'clientItemId': draft['client_item_id'],
          'sequenceNo': current.length + 1,
        };
        final itemSize = utf8.encode(jsonEncode(item)).length + 1;
        if (current.length >= _maxBatchItems ||
            (current.isNotEmpty && size + itemSize > maxBatchBytes)) {
          batches.add(current);
          current = [];
          size = utf8
              .encode(
                jsonEncode({
                  'clientBatchId': '00000000-0000-0000-0000-000000000000',
                  'operationId': operationId,
                  'items': [],
                }),
              )
              .length;
        }
        current.add(draft);
        size += itemSize;
      }
      if (current.isNotEmpty) batches.add(current);
      for (final batch in batches) {
        if (signInRequired) break;
        final body = <String, dynamic>{
          'clientBatchId': const Uuid().v4(),
          'operationId': operationId,
          'items': [
            for (var i = 0; i < batch.length; i++)
              {
                ...(batch[i]['payload'] as Map<String, dynamic>),
                'clientItemId': batch[i]['client_item_id'],
                'sequenceNo': i + 1,
              },
          ],
        };
        final type = drafts.first['registration_type'] as String;
        checkWorkspace();
        await _local.prepareUpload(body: body, registrationType: type);
        notifyCertificationDraftStatusChanged();
        await send({
          'client_batch_id': body['clientBatchId'],
          'operation_id': operationId,
          'response_json': jsonEncode({
            '_request': body,
            '_registrationType': type,
          }),
        });
      }
    }
    notifyCertificationDraftStatusChanged();
    return CertificationV2QueueResult(
      submitted: submitted,
      failed: failed,
      blocked: blocked,
      corrections: corrections,
      checked: checked,
      message: message,
    );
  }

  Future<bool> _restoreHistoryMatch(
    Map<String, dynamic> draft,
    List<Map<String, dynamic>> history,
  ) async {
    final matches = [
      for (final batch in history)
        if (batch['operationId'] == draft['operation_id'])
          for (final item in (batch['items'] as List).whereType<Map>())
            if (item['clientItemId'] == draft['client_item_id'] &&
                item['supersededByItemId'] == null &&
                item['correctionStatus'] != 'RESUBMITTED')
              (batch, item),
    ];
    if (matches.length != 1) return false;
    final (batch, item) = matches.single;
    final ref = batch['clientBatchId'];
    if (ref is! String ||
        ref.isEmpty ||
        batch['id'] is! String ||
        batch['id'] == '' ||
        item['status'] is! String ||
        item['status'] == '' ||
        (draft['client_batch_id'] != null && draft['client_batch_id'] != ref)) {
      return false;
    }
    final saved = {
      'client_batch_id': ref,
      'operation_id': draft['operation_id'],
    };
    await _save(
      saved,
      batch['status'] == 'PROCESSED' &&
              (batch['items'] as List).every((i) => i['status'] == 'APPLIED')
          ? 'PROCESSED'
          : 'FOLLOW_UP',
      batch,
    );
    await _applyResponse(saved, {
      ...batch,
      'items': [item],
    });
    return true;
  }

  // Earlier releases kept the POST error only on the draft. Persist an
  // identifiable reason before a failed lookup can replace the draft text.
  Future<_RetryPolicy> _blockedRetryPolicy(
    Map<String, dynamic> saved,
    Map<String, dynamic> envelope,
    List<Map<String, dynamic>> drafts,
  ) async {
    final code = envelope['_blockedHttpStatus'];
    if (code == 401) return _RetryPolicy.checkReceipt;
    if (code != null || envelope['_blockDetail'] != null) {
      return _RetryPolicy.blocked;
    }
    if (envelope['_legacyUncertain'] == true) return _RetryPolicy.checkReceipt;
    if (drafts.every(
      (row) => row['error_detail'] == 'Upload request returned HTTP 401.',
    )) {
      await _save(saved, 'UPLOAD_BLOCKED', {'_blockedHttpStatus': 401});
      return _RetryPolicy.checkReceipt;
    }
    if (drafts.every(
      (row) =>
          row['status'] == 'AWAITING_CONFIRMATION' &&
          '${row['error_detail']}'.startsWith(
            'Could not check upload receipt. No upload was resent.',
          ),
    )) {
      await _save(saved, 'UPLOAD_BLOCKED', {'_legacyUncertain': true});
      return _RetryPolicy.checkReceipt;
    }

    // Only a deliberate retry of a member of this batch may recover a
    // generic legacy block. A specific restriction on any member wins.
    for (final row in drafts) {
      final reason = row['error_detail']?.toString().trim() ?? '';
      if (!const {
        '',
        legacyUploadBlockMessage,
        retryBlockedUploadMessage,
        'Unauthorized',
      }.contains(reason)) {
        envelope['_blockDetail'] = reason;
        await _save(saved, 'UPLOAD_BLOCKED', {'_blockDetail': reason});
        return _RetryPolicy.blocked;
      }
    }
    return _RetryPolicy.cardOnly;
  }

  Map<String, dynamic> _saved(Map<String, dynamic> upload) =>
      Map<String, dynamic>.from(
        jsonDecode(upload['response_json'] as String? ?? '{}') as Map,
      );

  String? _safeMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map ? decoded['message']?.toString() : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _setRequestStatus(
    Map<String, dynamic> saved,
    String status,
    String message,
  ) async {
    final request = _saved(saved)['_request'] as Map?;
    for (final item in request?['items'] as List? ?? const []) {
      await _local.updateServerDraftStatus(
        '${item['clientItemId']}',
        status,
        clientBatchId: saved['client_batch_id'] as String,
        errorDetail: message,
      );
    }
  }

  Future<void> _save(
    Map<String, dynamic> saved,
    String status, [
    Map<String, dynamic>? response,
  ]) => _local.saveUpload(
    clientBatchId: saved['client_batch_id'] as String,
    operationId: saved['operation_id'] as String,
    batchId: response?['id']?.toString() ?? saved['batch_id']?.toString(),
    status: status,
    response: response,
  );

  String _verifiedBatchId(
    Map<String, dynamic> saved,
    Map<String, dynamic> response,
  ) {
    final id = response['id'];
    if (id is! String ||
        id.trim().isEmpty ||
        (saved['batch_id'] != null && saved['batch_id'] != id) ||
        response['clientBatchId'] != saved['client_batch_id'] ||
        response['operationId'] != saved['operation_id']) {
      throw const FormatException('Receipt does not match the saved upload');
    }
    return id;
  }

  Future<void> _storeResponse(
    Map<String, dynamic> saved,
    Map<String, dynamic> response,
  ) async {
    _verifiedBatchId(saved, response);
    final items = (response['items'] as List? ?? const []).whereType<Map>();
    final returnedIds = items
        .where(
          (item) => item['status'] != null && '${item['status']}'.isNotEmpty,
        )
        .map((item) => item['clientItemId'])
        .toSet();
    final request = _saved(saved)['_request'] as Map?;
    final missing = (request?['items'] as List? ?? const [])
        .whereType<Map>()
        .where((item) => !returnedIds.contains(item['clientItemId']));
    final followUp =
        missing.isNotEmpty ||
        items.any(
          (item) =>
              item['status'] == 'NEEDS_REVIEW' ||
              item['status'] == 'FAILED' ||
              item['status'] == 'PENDING' ||
              item['status'] == 'CLASSIFIED' ||
              item['status'] == 'WAITING_FOR_ACCOUNT',
        );
    final batchStatus = '${response['status'] ?? 'PROCESSING'}';
    await _save(
      saved,
      followUp && (batchStatus == 'PROCESSED' || batchStatus == 'PARTIAL')
          ? 'FOLLOW_UP'
          : batchStatus,
      response,
    );
    await _applyResponse(saved, response);
    for (final item in missing) {
      await _local.updateServerDraftStatus(
        '${item['clientItemId']}',
        'PENDING',
        clientBatchId: saved['client_batch_id'] as String,
        errorDetail: 'The server received this batch but has not returned this registration\'s status yet.',
      );
    }
    notifyCertificationDraftStatusChanged();
  }

  Future<void> _sendSaved(Map<String, dynamic> saved, String? workspace) async {
    final envelope = _saved(saved);
    final body = Map<String, dynamic>.from(envelope['_request'] as Map);
    final response = envelope['_registrationType'] == 'PRODUCER'
        ? await _upload.submitProducer(body)
        : await _upload.submitWarehouse(body);
    if (workspace != _local.activeWorkspaceId) {
      throw StateError('Account changed during upload');
    }
    // Record receipt and item statuses BEFORE polling. Any later GET failure
    // must not escape into the upload-error handler and schedule a new POST.
    final batchId = _verifiedBatchId(saved, response);
    await _local.recordUploadReceipt(
      clientBatchId: saved['client_batch_id'] as String,
      batchId: batchId,
      status: 'RECEIVED',
    );
    await _storeResponse(saved, response);
    final accepted = {...saved, 'batch_id': batchId};
    await _poll(accepted, response);
  }

  /// Refresh accepted uploads on dashboard open, resume, reconnect and timer.
  Future<void> pollProcessingBatches() => _exclusive(_pollExistingBatches);

  Future<void> _pollExistingBatches() async {
    for (final saved in await _local.pendingUploads()) {
      final batchId = saved['batch_id']?.toString();
      if (batchId == null || batchId.isEmpty) continue;
      try {
        final response = await _upload.status(batchId);
        await _storeResponse(saved, response);
      } catch (error) {
        await _refreshMessage(saved, _saved(saved), error);
      }
    }
  }

  Future<void> _refreshMessage(
    Map<String, dynamic> saved,
    Map<String, dynamic> response,
    Object error,
  ) async {
    for (final item
        in (response['items'] as List? ?? const []).whereType<Map>()) {
      final id = item['clientItemId']?.toString();
      if (id == null) continue;
      final serverMessage = item['errorDetail']?.toString();
      await _local.updateDraftMessage(
        id,
        '${serverMessage == null || serverMessage.isEmpty ? '' : '$serverMessage\n'}'
        'Could not refresh server status; showing the last confirmed status. $error',
        clientBatchId: saved['client_batch_id'] as String,
      );
    }
    notifyCertificationDraftStatusChanged();
  }

  Future<void> _poll(
    Map<String, dynamic> saved,
    Map<String, dynamic> response,
  ) async {
    for (var attempt = 0; attempt < pollAttempts; attempt++) {
      if (const [
        'PROCESSED',
        'PARTIAL',
        'FAILED',
      ].contains(response['status'])) {
        return;
      }
      await Future<void>.delayed(pollInterval);
      try {
        final next = await _upload.status(saved['batch_id'] as String);
        await _storeResponse(saved, next);
        response = next;
      } catch (error) {
        await _refreshMessage(saved, response, error);
        return;
      }
    }
  }

  Future<void> _applyResponse(
    Map<String, dynamic> saved,
    Map<String, dynamic> response,
  ) async {
    // Use each item's actual status. A batch outcome must not manufacture a
    // FAILED status for an item that the server still reports as PENDING.
    for (final item
        in (response['items'] as List? ?? const []).whereType<Map>()) {
      final id = item['clientItemId']?.toString();
      final status = item['status']?.toString();
      if (id == null || status == null || status.isEmpty) continue;
      if (item['supersededByItemId'] != null ||
          item['correctionStatus'] == 'RESUBMITTED') {
        continue;
      }
      await _local.updateServerDraftStatus(
        id,
        status,
        clientBatchId: saved['client_batch_id'] as String,
        errorDetail: _itemMessage(item),
      );
    }
  }

  String? _itemMessage(Map item) {
    final lines = <String>[];
    final error = item['errorDetail']?.toString().trim();
    if (error != null && error.isNotEmpty) lines.add(error);
    final details = item['details'];
    if (details is List) {
      for (final detail in details.whereType<Map>()) {
        final parts = [
          detail['field'],
          detail['reason'],
          detail['value'],
        ].where((v) => v != null && '$v'.trim().isNotEmpty).map((v) => '$v');
        if (parts.isNotEmpty) lines.add(parts.join(': '));
      }
    }
    if (item['status'] == 'NEEDS_REVIEW' && lines.isEmpty) {
      lines.add('An officer needs to review this registration.');
    }
    return lines.isEmpty ? null : lines.join('\n');
  }
}

class CertificationV2QueueResult {
  const CertificationV2QueueResult({
    this.submitted = 0,
    this.failed = 0,
    this.blocked = 0,
    this.corrections = 0,
    this.checked = 0,
    this.message,
  });
  final int submitted;
  final int failed;
  final int blocked;
  final int corrections;
  final int checked;
  final String? message;
}

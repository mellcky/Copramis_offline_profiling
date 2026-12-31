import 'dart:convert';

import 'certification_payload_store.dart';

import 'package:copramis_tool/app/core/services/database/database_constants.dart';
import 'package:copramis_tool/app/core/services/database/database_service.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/offline_operation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

/// Stores only certification-v2 data in the authenticated account workspace.
/// It never reads or writes traceability tables.
class CertificationV2LocalRepository {
  CertificationV2LocalRepository({DatabaseService? database})
    : _database = database ?? DatabaseService();

  final DatabaseService _database;
  final _payloads = CertificationPayloadStore();

  String? get activeWorkspaceId => _database.activeWorkspaceId;

  /// Import each server attempt once. Delivery repeats never replace local edits.
  Future<void> importCorrection({
    required OfflineOperation operation,
    required Map<String, dynamic> correction,
  }) async {
    String requiredId(String key) {
      final value = correction[key];
      if (value is! String || value.isEmpty) {
        throw FormatException('Missing correction $key');
      }
      return value;
    }

    final id = requiredId('id');
    final clientItemId = requiredId('clientItemId');
    final batchId = requiredId('batchId');
    final participantId = requiredId('participantId');
    if (correction['operationId'] != operation.id ||
        correction['status'] != 'REJECTED' ||
        !const [
          'AWAITING_DELIVERY',
          'DELIVERED',
        ].contains(correction['correctionStatus']) ||
        correction['supersededByItemId'] != null) {
      throw const FormatException(
        'Not a current correction for this operation',
      );
    }
    final database = await _database.database;
    final raw = await _payloads.encode(database, jsonEncode(correction));
    final payload = correction['payload'];
    final encodedPayload = payload is Map
        ? await _payloads.encode(database, jsonEncode(payload))
        : null;
    final emptyPayload = await _payloads.encode(database, '{}');
    await database.transaction((txn) async {
      final saved = await txn.query(
        DbConstants.certificationV2Corrections,
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [id],
      );
      final drafts = await txn.query(
        DbConstants.certificationV2Drafts,
        columns: ['operation_id', 'status', 'client_batch_id'],
        where: 'client_item_id = ?',
        whereArgs: [clientItemId],
      );
      if (drafts.isNotEmpty && drafts.single['operation_id'] != operation.id) {
        throw const FormatException(
          'Correction identity belongs to another operation',
        );
      }
      if (saved.isNotEmpty && drafts.isNotEmpty) return;
      // The correction is also proof that its original request was received.
      // Recover a lost receipt rather than replaying that request on Push.
      if (drafts.isNotEmpty &&
          drafts.single['client_batch_id'] != null &&
          !const ['DRAFT', 'READY_TO_SYNC'].contains(drafts.single['status'])) {
        await txn.update(
          DbConstants.certificationV2Uploads,
          {'batch_id': batchId, 'status': 'PARTIAL'},
          where: 'client_batch_id = ? AND batch_id IS NULL',
          whereArgs: [drafts.single['client_batch_id']],
        );
      }
      // Preserve unsent edits. A newly discovered server rejection resolves an
      // uncertain receipt and must not remain eligible for request replay.
      final preserve =
          drafts.isNotEmpty &&
          const ['DRAFT', 'READY_TO_SYNC'].contains(drafts.single['status']);
      if (!preserve) {
        final note =
            correction['errorDetail']?.toString() ??
            'Correct the returned registration.';
        final values = <String, Object?>{
          'status': 'NEEDS_CORRECTION',
          'client_batch_id': null,
          'error_detail': encodedPayload == null && drafts.isEmpty
              ? '$note\nThe original payload is unavailable. Re-enter the registration details using this existing correction.'
              : note,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'payload_json': ?encodedPayload,
        };
        if (drafts.isEmpty) {
          await txn.insert(DbConstants.certificationV2Drafts, {
            ...values,
            'client_item_id': clientItemId,
            'operation_id': operation.id,
            'registration_type':
                operation.registrationType ==
                    OfflineRegistrationType.warehouseOwner
                ? 'WAREHOUSE_OWNER'
                : 'PRODUCER',
            'payload_json': encodedPayload ?? emptyPayload,
          });
        } else {
          await txn.update(
            DbConstants.certificationV2Drafts,
            values,
            where: 'client_item_id = ?',
            whereArgs: [clientItemId],
          );
        }
      }
      await txn.insert(DbConstants.certificationV2Corrections, {
        'id': id,
        'operation_id': operation.id,
        'client_item_id': clientItemId,
        'batch_id': batchId,
        'participant_id': participantId,
        'raw_json': raw,
        'correction_status': correction['correctionStatus'],
        'delivered_at': correction['correctionDeliveredAt'],
        'ack_pending': correction['correctionStatus'] == 'DELIVERED' ? 0 : 1,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    });
  }

  Future<List<Map<String, Object?>>> pendingCorrectionAcknowledgements() async {
    final database = await _database.database;
    return database.query(
      DbConstants.certificationV2Corrections,
      columns: ['id', 'operation_id', 'client_item_id'],
      where: 'ack_pending = 1',
    );
  }

  Future<void> recordCorrectionAcknowledgement(
    Map<String, dynamic> response,
  ) async {
    if (response['itemId'] is! String ||
        !const [
          'DELIVERED',
          'RESUBMITTED',
        ].contains(response['correctionStatus'])) {
      throw const FormatException('Invalid correction acknowledgement');
    }
    final database = await _database.database;
    await database.update(
      DbConstants.certificationV2Corrections,
      {
        'correction_status': response['correctionStatus'],
        'delivered_at': response['correctionDeliveredAt'],
        'ack_pending': 0,
      },
      where: 'id = ? AND operation_id = ? AND client_item_id = ?',
      whereArgs: [
        response['itemId'],
        response['operationId'],
        response['clientItemId'],
      ],
    );
  }

  Future<void> saveOperations(List<OfflineOperation> operations) async {
    final database = await _database.database;
    final existing = await _payloads.query(
      database,
      DbConstants.certificationV2Operations,
      columns: ['id', 'raw_json'],
    );
    final availableIds = operations.map((operation) => operation.id).toSet();
    final verifiedAt = DateTime.now().toUtc().toIso8601String();
    final batch = database.batch();
    for (final operation in operations) {
      final raw = operation.toJson()
        ..['isAvailable'] = true
        ..['lastVerifiedAt'] = verifiedAt;
      batch.insert(DbConstants.certificationV2Operations, {
        'id': operation.id,
        'code': operation.code,
        'name': operation.name,
        'registration_type': operation.registrationType.name,
        'operation_type': operation.operationType.name,
        'ward_ids_json': jsonEncode(operation.wardIds),
        'raw_json': jsonEncode(raw),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    // A successful server pull is authoritative. Keep unavailable operations
    // for their local drafts/history, but prevent them from being selected for
    // a new registration or treated as uploadable.
    for (final row in existing) {
      final id = row['id']?.toString();
      if (id == null || availableIds.contains(id)) continue;
      final raw = jsonDecode(row['raw_json'] as String) as Map<String, dynamic>;
      raw['isAvailable'] = false;
      raw['lastVerifiedAt'] = verifiedAt;
      batch.update(
        DbConstants.certificationV2Operations,
        {'raw_json': jsonEncode(raw)},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<OfflineOperation>> loadOperations() async {
    final database = await _database.database;
    final rows = await _payloads.query(
      database,
      DbConstants.certificationV2Operations,
      orderBy: 'name COLLATE NOCASE',
    );
    return rows
        .map(
          (row) => OfflineOperation.fromJson(
            jsonDecode(row['raw_json'] as String) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<void> saveReferenceData({
    required String operationId,
    required String kind,
    required dynamic payload,
  }) async {
    final database = await _database.database;
    await database.insert(DbConstants.certificationV2ReferenceData, {
      'operation_id': operationId,
      'kind': kind,
      'payload_json': await _payloads.encode(database, jsonEncode(payload)),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<bool> isOperationReady(String operationId) async {
    final database = await _database.database;
    final operations = await _payloads.query(
      database,
      DbConstants.certificationV2Operations,
      columns: ['registration_type'],
      where: 'id = ?',
      whereArgs: [operationId],
      limit: 1,
    );
    if (operations.isEmpty) return false;
    final rows = await _payloads.query(
      database,
      DbConstants.certificationV2ReferenceData,
      columns: ['kind'],
      where: 'operation_id = ?',
      whereArgs: [operationId],
    );
    final kinds = rows.map((row) => row['kind']).toSet();
    final requiredKinds = <String>{
      'field-specs',
      'crops',
      'locations',
      'amcos',
      'documents',
      if (operations.single['registration_type'] ==
          OfflineRegistrationType.warehouseOwner.name)
        'warehouse-activities',
    };
    return requiredKinds.every(kinds.contains);
  }

  Future<dynamic> loadReferenceData({
    required String operationId,
    required String kind,
  }) async {
    final database = await _database.database;
    final rows = await _payloads.query(
      database,
      DbConstants.certificationV2ReferenceData,
      columns: ['payload_json'],
      where: 'operation_id = ? AND kind = ?',
      whereArgs: [operationId, kind],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return jsonDecode(rows.single['payload_json'] as String);
  }

  /// Prepares the cached data a registration screen needs before navigation.
  Future<Map<String, dynamic>> loadOperationReferenceBundle(
    String operationId,
  ) async {
    const kinds = [
      'amcos',
      'field-specs',
      'crops',
      'locations',
      'documents',
      'warehouse-activities',
    ];
    final values = await Future.wait(
      kinds.map(
        (kind) => loadReferenceData(operationId: operationId, kind: kind),
      ),
    );
    return {
      for (var index = 0; index < kinds.length; index++)
        kinds[index]: values[index],
    };
  }

  /// Searches the AMCOS catalogue already cached for an operation. This is
  /// deliberately local-only: typing in the picker must never hit the API.
  Future<List<Map<String, dynamic>>> searchAmcos({
    required String operationId,
    required String query,
  }) async {
    final payload = await loadReferenceData(
      operationId: operationId,
      kind: 'amcos',
    );
    final rows = payload is Map<String, dynamic>
        ? payload['cooperatives'] ?? payload['amcos'] ?? const []
        : payload is List
        ? payload
        : const [];
    if (rows is! List) return const [];
    final normalized = query.trim().toLowerCase();
    return rows
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .where(
          (item) =>
              normalized.isEmpty ||
              '${item['name'] ?? ''}'.toLowerCase().contains(normalized) ||
              '${item['certificateNumber'] ?? ''}'.toLowerCase().contains(
                normalized,
              ),
        )
        .toList();
  }

  Future<String> saveDraft({
    required String operationId,
    required String registrationType,
    required Map<String, dynamic> payload,
    String? clientItemId,
    String status = 'DRAFT',
  }) async {
    final database = await _database.database;
    final draftId = clientItemId ?? const Uuid().v4();
    final values = <String, Object?>{
      'operation_id': operationId,
      'registration_type': registrationType,
      'payload_json': await _payloads.encode(database, jsonEncode(payload)),
      'status': status,
      // Editing detaches the draft from its immutable earlier request.
      'client_batch_id': null,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    await database.transaction((txn) async {
      final changed = await txn.update(
        DbConstants.certificationV2Drafts,
        values,
        where: 'client_item_id = ? AND operation_id = ?',
        whereArgs: [draftId, operationId],
      );
      if (changed == 0) {
        await txn.insert(DbConstants.certificationV2Drafts, {
          ...values,
          'client_item_id': draftId,
        });
      }
    });
    return draftId;
  }

  /// Returns only records that may safely be submitted by the active
  /// operation. Drafts belonging to another operation always remain local.
  Future<List<Map<String, dynamic>>> readyDrafts({
    required String operationId,
  }) async {
    final database = await _database.database;
    final rows = await _payloads.query(
      database,
      DbConstants.certificationV2Drafts,
      where: 'operation_id = ? AND status IN (?, ?)',
      whereArgs: [operationId, 'READY_TO_SYNC', 'RETRY'],
      orderBy: 'created_at ASC',
    );
    return rows
        .map(
          (row) => {
            ...row,
            'payload': jsonDecode(row['payload_json'] as String),
          },
        )
        .toList();
  }

  /// Manual Push uploads ready work and checks recoverable server outcomes.
  /// Rejected/downloaded corrections require an explicit edit and ready save.
  /// Individual card actions use [readyDrafts] for their upload eligibility.
  Future<List<Map<String, dynamic>>> pushableDrafts({
    required String operationId,
  }) async =>
      (await loadDrafts(operationId: operationId))
          .where(
            (draft) => const [
              'READY_TO_SYNC',
              'RETRY',
              'AWAITING_CONFIRMATION',
              'UPLOAD_BLOCKED',
              'PENDING',
              'CLASSIFIED',
              'WAITING_FOR_ACCOUNT',
              'FAILED',
            ].contains(draft['status']),
          )
          .toList()
        ..sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));

  Future<int> readyDraftCount({required String operationId}) async {
    final database = await _database.database;
    return Sqflite.firstIntValue(
          await database.rawQuery(
            'SELECT COUNT(*) FROM ${DbConstants.certificationV2Drafts} '
            "WHERE operation_id = ? AND status IN ('READY_TO_SYNC', 'RETRY', 'AWAITING_CONFIRMATION', 'UPLOAD_BLOCKED', 'PENDING', 'CLASSIFIED', 'WAITING_FOR_ACCOUNT', 'FAILED')",
            [operationId],
          ),
        ) ??
        0;
  }

  /// Includes records waiting for a server worker after their batch was accepted.
  Future<int> activeSyncCount() async {
    final database = await _database.database;
    final result = await database.rawQuery(
      'SELECT COUNT(*) AS total FROM ${DbConstants.certificationV2Drafts} '
      'WHERE status IN (?, ?, ?, ?, ?, ?, ?)',
      const [
        'READY_TO_SYNC',
        'RETRY',
        'PENDING',
        'CLASSIFIED',
        'WAITING_FOR_ACCOUNT',
        'AWAITING_CONFIRMATION',
        'UPLOAD_BLOCKED',
      ],
    );
    return (result.first['total'] as int?) ?? 0;
  }

  /// Counts locally saved v2 applications by lifecycle status for device
  /// management screens. This never calls the network.
  Future<Map<String, int>> draftStatusCounts({String? operationId}) async {
    final database = await _database.database;
    final rows = await database.rawQuery(
      'SELECT status, COUNT(*) AS total '
      'FROM ${DbConstants.certificationV2Drafts} '
      '${operationId == null ? '' : 'WHERE operation_id = ? '}'
      'GROUP BY status',
      operationId == null ? const [] : [operationId],
    );
    return {
      for (final row in rows)
        row['status']?.toString() ?? 'DRAFT': (row['total'] as int?) ?? 0,
    };
  }

  /// Removes only records that have already reached the server. Draft, pending,
  /// rejected, and system-failed records are always retained on the device.
  Future<int> purgeSyncedDrafts() async {
    final database = await _database.database;
    return database.delete(
      DbConstants.certificationV2Drafts,
      where: 'status IN (?, ?)',
      whereArgs: const ['APPLIED', 'NEEDS_REVIEW'],
    );
  }

  /// All locally saved certification applications, including drafts that have
  /// not been submitted for sync yet. These are separate from legacy grower
  /// registrations and must be shown from the active account workspace.
  Future<List<Map<String, dynamic>>> loadDrafts({String? operationId}) async {
    final database = await _database.database;
    final rows = await _payloads.query(
      database,
      DbConstants.certificationV2Drafts,
      where: operationId == null ? null : 'operation_id = ?',
      whereArgs: operationId == null ? null : [operationId],
      orderBy: 'updated_at DESC, created_at DESC',
    );
    return rows
        .map(
          (row) => {
            ...row,
            'payload': jsonDecode(row['payload_json'] as String),
          },
        )
        .toList();
  }

  Future<void> updateDraftStatus(
    String clientItemId,
    String status, {
    String? errorDetail,
  }) async {
    final database = await _database.database;
    await database.update(
      DbConstants.certificationV2Drafts,
      {
        'status': status,
        'error_detail': errorDetail,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'client_item_id = ?',
      whereArgs: [clientItemId],
    );
  }

  Future<void> saveUpload({
    required String clientBatchId,
    required String operationId,
    required String status,
    String? batchId,
    Map<String, dynamic>? response,
  }) async {
    final database = await _database.database;
    final existing = await _payloads.query(
      database,
      DbConstants.certificationV2Uploads,
      where: 'client_batch_id = ?',
      whereArgs: [clientBatchId],
    );
    final previous = existing.isEmpty || existing.first['response_json'] == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(
            jsonDecode(existing.first['response_json'] as String) as Map,
          );
    // Keep the original request even after a server response replaces its status.
    final saved = <String, dynamic>{
      ...?response,
      if (previous['_request'] != null) '_request': previous['_request'],
      if (previous['_registrationType'] != null)
        '_registrationType': previous['_registrationType'],
    };
    await database.insert(DbConstants.certificationV2Uploads, {
      'client_batch_id': clientBatchId,
      'operation_id': operationId,
      'batch_id': batchId,
      'status': status,
      'response_json': await _payloads.encode(database, jsonEncode(saved)),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Persist the immutable request and reserve its drafts in one transaction.
  /// A crash or lost HTTP reply must not turn the next push into a new batch.
  Future<void> prepareUpload({
    required Map<String, dynamic> body,
    required String registrationType,
  }) async {
    final database = await _database.database;
    final storedRequest = await _payloads.encode(
      database,
      jsonEncode({'_request': body, '_registrationType': registrationType}),
    );
    await database.transaction((txn) async {
      await txn.insert(DbConstants.certificationV2Uploads, {
        'client_batch_id': body['clientBatchId'],
        'operation_id': body['operationId'],
        'status': 'UNCONFIRMED',
        'response_json': storedRequest,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      for (final item in body['items'] as List) {
        await txn.update(
          DbConstants.certificationV2Drafts,
          {
            'status': 'AWAITING_CONFIRMATION',
            'client_batch_id': body['clientBatchId'],
            'error_detail': null,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          where: 'client_item_id = ?',
          whereArgs: [item['clientItemId']],
        );
      }
    });
  }

  /// A retry may wait several seconds for receipt checks. Do not send a
  /// stale batch if any member was edited or synced during that time.
  Future<bool> reserveBlockedRetry({
    required String operationId,
    required String clientBatchId,
    required List<Map<String, dynamic>> drafts,
    required int? expectedUploadId,
  }) async {
    final database = await _database.database;
    return database.transaction((txn) async {
      for (final draft in drafts) {
        final matches = await txn.query(
          DbConstants.certificationV2Drafts,
          columns: ['id'],
          where:
              'operation_id = ? AND client_item_id = ? AND client_batch_id IS ? '
              'AND status = ? AND updated_at IS ?',
          whereArgs: [
            operationId,
            draft['client_item_id'],
            draft['client_batch_id'],
            draft['status'],
            draft['updated_at'],
          ],
        );
        if (matches.length != 1) return false;
      }
      final changed = await txn.update(
        DbConstants.certificationV2Uploads,
        {
          'status': 'UNCONFIRMED',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where:
            'operation_id = ? AND client_batch_id = ? AND batch_id IS NULL AND status = ?'
            "${expectedUploadId == null ? '' : ' AND id = ?'}",
        whereArgs: [
          operationId,
          clientBatchId,
          'UPLOAD_BLOCKED',
          ?expectedUploadId,
        ],
      );
      return changed == 1;
    });
  }

  /// Update transport information without overwriting the last server status.
  Future<void> updateDraftMessage(
    String clientItemId,
    String message, {
    String? clientBatchId,
  }) async {
    final database = await _database.database;
    await database.update(
      DbConstants.certificationV2Drafts,
      {'error_detail': message},
      where:
          'client_item_id = ?${clientBatchId == null ? '' : ' AND client_batch_id = ?'}',
      whereArgs: [clientItemId, ?clientBatchId],
    );
  }

  /// An old batch must never overwrite a corrected draft or a newer attempt.
  /// Legacy accepted records without a binding are adopted on first refresh.
  Future<void> updateServerDraftStatus(
    String clientItemId,
    String status, {
    required String clientBatchId,
    String? errorDetail,
  }) async {
    final database = await _database.database;
    await database.update(
      DbConstants.certificationV2Drafts,
      {
        'status': status,
        'error_detail': errorDetail,
        'client_batch_id': clientBatchId,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where:
          'client_item_id = ? AND (client_batch_id = ? OR '
          "(client_batch_id IS NULL AND status NOT IN ('DRAFT', 'READY_TO_SYNC', 'NEEDS_CORRECTION')))",
      whereArgs: [clientItemId, clientBatchId],
    );
  }

  Future<List<Map<String, dynamic>>> pendingUploads({
    String? operationId,
  }) async {
    final database = await _database.database;
    return _payloads.query(
      database,
      DbConstants.certificationV2Uploads,
      // Review and system-failure outcomes may later change on the server.
      where:
          'status IN (?, ?, ?, ?, ?, ?, ?, ?)${operationId == null ? '' : ' AND operation_id = ?'}',
      whereArgs: [
        'UNCONFIRMED',
        'UPLOAD_BLOCKED',
        'RECEIVED',
        'PROCESSING',
        'PARTIAL',
        'FAILED',
        'FAILED_HANDLED',
        'FOLLOW_UP',
        ?operationId,
      ],
    );
  }

  /// Persist server receipt before reading/writing attachment-bearing content.
  Future<void> recordUploadReceipt({
    required String clientBatchId,
    required String batchId,
    required String status,
  }) async {
    final database = await _database.database;
    await database.update(
      DbConstants.certificationV2Uploads,
      {
        'batch_id': batchId,
        'status': status,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'client_batch_id = ?',
      whereArgs: [clientBatchId],
    );
  }

  /// Resolve the current attempt, including accepted batches that have settled.
  /// Older app versions did not bind drafts, so inspect saved item identities.
  Future<Map<String, dynamic>?> uploadForDraft({
    required String operationId,
    required String clientItemId,
  }) async {
    final database = await _database.database;
    final drafts = await _payloads.query(
      database,
      DbConstants.certificationV2Drafts,
      where: 'operation_id = ? AND client_item_id = ?',
      whereArgs: [operationId, clientItemId],
    );
    if (drafts.isEmpty) return null;
    final clientBatchId = drafts.single['client_batch_id'];
    final uploads = await _payloads.query(
      database,
      DbConstants.certificationV2Uploads,
      where:
          'operation_id = ?${clientBatchId == null ? '' : ' AND client_batch_id = ?'}',
      whereArgs: [operationId, ?clientBatchId],
      orderBy: 'id DESC',
    );
    for (final upload in uploads) {
      if (clientBatchId != null) return upload;
      final saved =
          jsonDecode(upload['response_json'] as String? ?? '{}') as Map;
      final items = (saved['_request'] as Map?)?['items'] ?? saved['items'];
      if (items is List &&
          items.whereType<Map>().any(
            (item) => item['clientItemId'] == clientItemId,
          )) {
        return upload;
      }
    }
    return null;
  }

  Future<void> markDraftRejected({
    required String clientItemId,
    required String errorDetail,
  }) async {
    final database = await _database.database;
    await database.update(
      DbConstants.certificationV2Drafts,
      {'status': 'REJECTED', 'error_detail': errorDetail},
      where: 'client_item_id = ?',
      whereArgs: [clientItemId],
    );
  }

  Future<List<Map<String, dynamic>>> rejectedDrafts(String operationId) async {
    final database = await _database.database;
    final rows = await _payloads.query(
      database,
      DbConstants.certificationV2Drafts,
      where: 'operation_id = ? AND status = ?',
      whereArgs: [operationId, 'REJECTED'],
      orderBy: 'updated_at DESC',
    );
    return rows
        .map(
          (row) => {
            ...row,
            'payload': jsonDecode(row['payload_json'] as String),
          },
        )
        .toList();
  }
}

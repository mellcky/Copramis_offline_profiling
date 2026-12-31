import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:copramis_tool/app/core/config/environment_config.dart';
import 'package:copramis_tool/app/core/services/storage/secure_storage_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:copramis_tool/app/core/services/database/database_service.dart';
import 'package:copramis_tool/app/core/services/database/database_constants.dart';
import 'package:copramis_tool/app/core/services/database/database_migrations.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_local_repository.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_upload_queue.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_upload_repository.dart';
import 'package:copramis_tool/app/features/dashboard/views/widgets/certification_draft_status_badge.dart';
import 'package:copramis_tool/app/features/dashboard/views/widgets/dashboard_sync_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('upload HTTP recovery', () {
    setUp(() {
      dotenv.testLoad(
        fileInput: 'ENVIRONMENT=development\nDEV_BASE_URL=https://example.test',
      );
      addTearDown(() {
        EnvironmentConfig.setActiveAuthRealm('portal');
        dotenv.clean();
      });
    });
    test('generic gateway 404 is inconclusive', () async {
      final api = CertificationV2UploadRepository(
        storage: _Session(),
        client: MockClient(
          (req) async => http.Response('<html>Not Found</html>', 404),
        ),
      );
      await expectLater(
        api.lookupByClientBatchId('original', operationId: 'op-1'),
        throwsA(anything),
      );
    });
    test(
      'COPRAMIS scoped receipt miss is eligible for another check',
      () async {
        final api = CertificationV2UploadRepository(
          storage: _Session(),
          client: MockClient(
            (req) async => http.Response(
              '{"status":404,"error":"NotFound","message":"Offline upload receipt not found"}',
              404,
            ),
          ),
        );
        expect(
          await api.lookupByClientBatchId('original', operationId: 'op-1'),
          isNull,
        );
      },
    );
    test('missing credentials must never send Bearer null', () async {
      final seen = <String?>[];
      final api = CertificationV2UploadRepository(
        storage: _NoToken(),
        client: MockClient((req) async {
          seen.add(req.headers['Authorization']);
          return http.Response('{}', 401);
        }),
      );
      await expectLater(
        api.lookupByClientBatchId('original', operationId: 'op-1'),
        throwsA(isA<CertificationV2UploadException>()),
      );
      expect(seen, isEmpty);
    });
    for (final realm in ['portal', 'backoffice']) {
      test(
        '$realm history pages skip other users and include pending items',
        () async {
          EnvironmentConfig.setActiveAuthRealm(realm);
          final mine = {
            'id': 'batch',
            'clientBatchId': 'ref',
            'operationId': 'op',
            'participantId': 'participant',
            'submittedByUserId': 'me',
          };
          final requests = <Uri>[];
          final api = CertificationV2UploadRepository(
            storage: _Session(),
            client: MockClient((req) async {
              final uri = req.url;
              requests.add(uri);
              expect(uri.path, contains('/$realm/api/v2/offline/uploads'));
              if (uri.path.endsWith('/batch')) {
                return http.Response(
                  jsonEncode({
                    ...mine,
                    'items': [
                      {'status': 'PENDING'},
                    ],
                  }),
                  200,
                );
              }
              expect(uri.queryParameters['operationId'], 'op');
              final first = uri.queryParameters['page'] == '0';
              return http.Response(
                jsonEncode({
                  'last': !first,
                  'content': [
                    first
                        ? {...mine, 'id': 'other', 'submittedByUserId': 'other'}
                        : mine,
                  ],
                }),
                200,
              );
            }),
          );
          final results = await api.uploadHistory('op');
          expect(results.single['id'], 'batch');
          expect(requests, hasLength(3));
        },
      );
    }
    test(
      '401 refreshes once and sends identical bytes with the new token',
      () async {
        final session = _Session();
        final bodies = <String>[];
        final api = CertificationV2UploadRepository(
          storage: session,
          client: MockClient((req) async {
            bodies.add(req.body);
            if (bodies.length == 1) return http.Response('', 401);
            expect(req.headers['Authorization'], 'Bearer new');
            return http.Response('{"id":"batch"}', 202);
          }),
        );
        await api.submitProducer({
          'clientBatchId': 'saved',
          'items': [
            {'clientItemId': 'one'},
          ],
        });
        expect(session.refreshes, 1);
        expect(bodies, hasLength(2));
        expect(bodies.last, bodies.first);
      },
    );
  });
  late Directory directory;
  late DatabaseService database;
  late CertificationV2LocalRepository local;
  late _Server server;
  CertificationV2UploadQueue queue({int polls = 1}) =>
      CertificationV2UploadQueue(
        local: local,
        upload: server,
        pollAttempts: polls,
        pollInterval: Duration.zero,
        receiptRetryInterval: Duration.zero,
      );

  Future<void> draft(
    String id, {
    String operation = 'op-1',
    String type = 'PRODUCER',
    String status = 'READY_TO_SYNC',
  }) => local.saveDraft(
    operationId: operation,
    registrationType: type,
    clientItemId: id,
    payload: {
      'party': {'legalName': id, 'tinNumber': '123'},
    },
    status: status,
  );
  Future<Map<String, dynamic>> record(String id) async =>
      (await local.loadDrafts()).singleWhere(
        (draft) => draft['client_item_id'] == id,
      );

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    directory = await Directory.systemTemp.createTemp(
      'copramis_upload_recovery_',
    );
    database = DatabaseService.forTesting(databaseDirectory: directory.path);
    await database.activateWorkspace(List.filled(64, 'a').join());
    local = CertificationV2LocalRepository(database: database);
    server = _Server();
  });
  tearDown(() async {
    await database.deactivateWorkspace();
    await directory.delete(recursive: true);
  });

  const legacyBlock =
      'Upload blocked. Ask support to verify the original upload before trying again.';

  Future<Map<String, dynamic>> blockedBatch({
    List<String> ids = const ['one'],
    String type = 'PRODUCER',
    String detail = legacyBlock,
  }) async {
    for (final id in ids) {
      await draft(id, type: type);
    }
    server.onPost = (_) async =>
        throw const CertificationV2UploadException(401, '');
    await queue().pushReadyDrafts(operationId: 'op-1');
    final original = server.posts.single;
    // Older releases retained the immutable request but lost the HTTP reason.
    await local.saveUpload(
      clientBatchId: original['clientBatchId'],
      operationId: 'op-1',
      status: 'UPLOAD_BLOCKED',
    );
    for (final id in ids) {
      await local.updateDraftStatus(id, 'UPLOAD_BLOCKED', errorDetail: detail);
    }
    return original;
  }

  Future<CertificationV2QueueResult> retry() =>
      queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');

  test(
    'portal refresh then three scoped misses sends the saved request once',
    () async {
      dotenv.testLoad(
        fileInput: 'ENVIRONMENT=development\nDEV_BASE_URL=https://example.test',
      );
      addTearDown(dotenv.clean);
      EnvironmentConfig.setActiveAuthRealm('portal');
      final original = await blockedBatch();
      final session = _Session();
      final calls = <http.Request>[];
      final api = CertificationV2UploadRepository(
        storage: session,
        client: MockClient((request) async {
          calls.add(request);
          if (calls.length == 1) return http.Response('', 401);
          if (request.method == 'GET') {
            return http.Response(
              '{"status":404,"error":"NotFound","message":"Offline upload receipt not found"}',
              404,
            );
          }
          return http.Response(
            jsonEncode(_response(original, ['APPLIED'])),
            202,
          );
        }),
      );
      final result = await CertificationV2UploadQueue(
        local: local,
        upload: api,
        receiptRetryInterval: Duration.zero,
        pollAttempts: 0,
      ).runDraftAction(operationId: 'op-1', clientItemId: 'one');
      expect(result.submitted, 1);
      expect(session.refreshes, 1);
      expect(calls.map((r) => r.method), ['GET', 'GET', 'GET', 'GET', 'POST']);
      expect(calls[1].headers['Authorization'], 'Bearer new');
      for (final lookup in calls.take(4)) {
        expect(lookup.url.path, endsWith('/uploads/by-client-batch-id'));
        expect(lookup.url.queryParameters, {
          'operationId': 'op-1',
          'clientBatchId': original['clientBatchId'],
        });
      }
      expect(calls.last.url.path, endsWith('/uploads/producer'));
      expect(calls.last.body, jsonEncode(original));
      expect((await record('one'))['status'], 'APPLIED');
    },
  );

  test('a newer block during the checks cancels a stale retry', () async {
    final original = await blockedBatch();
    server.onLookup = (_) async {
      if (server.lookupOperations.length == 3) {
        await local.saveUpload(
          clientBatchId: original['clientBatchId'],
          operationId: 'op-1',
          status: 'UPLOAD_BLOCKED',
          response: {'_blockedHttpStatus': 409},
        );
      }
      return null;
    };
    expect((await retry()).submitted, 0);
    expect(server.posts, [original]);
  });

  test(
    'a new denial on a manual retry remains blocked on the next attempt',
    () async {
      final original = await blockedBatch();
      server.onPost = (_) async =>
          throw const CertificationV2UploadException(403, 'forbidden');
      expect((await retry()).blocked, 1);
      expect((await retry()).blocked, 1);
      expect(server.posts, [original, original]);
    },
  );

  for (final type in ['PRODUCER', 'WAREHOUSE_OWNER']) {
    test(
      'explicit retry recovers a missing legacy $type batch exactly once',
      () async {
        final original = await blockedBatch(ids: ['one', 'two'], type: type);
        await queue().recoverOutstandingReceipts();
        expect(server.lookupOperations, isEmpty);
        expect((await queue().pushReadyDrafts(operationId: 'op-1')).blocked, 2);
        expect(server.posts, [original]);
        await draft('unrelated');
        final refs = <String>[];
        server.onLookup = (ref) async {
          refs.add(ref);
          return null;
        };
        server.onPost = (body) async => _response(body, ['APPLIED', 'APPLIED']);
        final results = await Future.wait([retry(), retry()]);
        expect(results.first.submitted, 2);
        expect(results.last.submitted, 0);
        expect(refs, List.filled(3, original['clientBatchId']));
        expect(server.lookupOperations, everyElement('op-1'));
        expect(server.types, [type, type]);
        expect(server.posts, [original, original]);
        expect((await record('one'))['status'], 'APPLIED');
        expect((await record('two'))['status'], 'APPLIED');
        expect((await record('unrelated'))['status'], 'READY_TO_SYNC');
      },
    );
  }

  test(
    'existing receipt wins over earlier misses for a blocked upload',
    () async {
      final original = await blockedBatch();
      server.onLookup = (_) async => server.lookupOperations.length < 3
          ? null
          : _response(original, ['APPLIED']);
      expect((await retry()).checked, 1);
      expect(server.posts, [original]);
      expect((await record('one'))['status'], 'APPLIED');
    },
  );

  test(
    'inconclusive checks do not authorize a blocked retry across restarts',
    () async {
      final original = await blockedBatch();
      server.onLookup = (_) async => server.lookupOperations.length <= 2
          ? null
          : throw const FormatException('gateway 404');
      await retry();
      expect(server.posts, [original]);
      server.onLookup = (_) async => null;
      server.onPost = (body) async => _response(body, ['APPLIED']);
      expect((await retry()).submitted, 1);
      expect(server.lookupOperations, hasLength(6));
      expect(server.posts, [original, original]);
    },
  );

  test(
    'a lost reply to a blocked retry is recovered without another POST',
    () async {
      final original = await blockedBatch();
      server.onPost = (_) async => throw const SocketException('lost reply');
      await retry();
      expect(server.posts, [original, original]);
      expect((await local.pendingUploads()).single['status'], 'UNCONFIRMED');
      server.onLookup = (_) async => _response(original, ['APPLIED']);
      await queue().recoverOutstandingReceipts();
      await retry();
      expect((await record('one'))['status'], 'APPLIED');
      expect(server.posts, [original, original]);
    },
  );

  test(
    'editing a sibling during the last check cancels the entire retry',
    () async {
      final original = await blockedBatch(ids: ['one', 'two']);
      server.onLookup = (_) async {
        if (server.lookupOperations.length == 3) await draft('two');
        return null;
      };
      expect((await retry()).submitted, 0);
      expect(server.posts, [original]);
      expect((await record('two'))['status'], 'READY_TO_SYNC');
    },
  );

  for (final code in [403, 409]) {
    test(
      'legacy HTTP $code detail stays blocked after repeated misses',
      () async {
        final detail = 'Upload request returned HTTP $code.';
        final original = await blockedBatch(detail: detail);
        await retry();
        await retry();
        expect(server.posts, [original]);
        expect((await record('one'))['error_detail'], detail);
      },
    );
  }

  test(
    'an unexplained server restriction never becomes a generic retry',
    () async {
      final original = await blockedBatch(detail: 'Operation suspended');
      for (var i = 0; i < 2; i++) {
        expect((await retry()).blocked, 1);
        expect((await record('one'))['error_detail'], 'Operation suspended');
      }
      expect(server.posts, [original]);
    },
  );

  test(
    'an uncertain upload needs a receipt check, not a batch status poll',
    () async {
      await draft('one');
      server.onPost = (_) async => throw const SocketException('response lost');
      await queue().pushReadyDrafts(operationId: 'op-1');
      server.onLookup = (_) async =>
          _response(server.posts.single, ['APPLIED']);
      await queue().pollProcessingBatches();
      expect(server.lookupOperations, isEmpty);
      expect((await record('one'))['status'], 'AWAITING_CONFIRMATION');
      await queue().recoverOutstandingReceipts();
      expect((await record('one'))['status'], 'APPLIED');
      expect(server.posts, hasLength(1));
    },
  );
  for (final code in [403, 409]) {
    test('lookup $code then 404s should never authorize replay', () async {
      await draft('one');
      server.onPost = (_) async => throw const SocketException('response lost');
      await queue().pushReadyDrafts(operationId: 'op-1');
      server.onLookup = (_) async => throw CertificationV2UploadException(
        code,
        '{"message":"Do not replay"}',
      );
      await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
      expect((await record('one'))['status'], 'UPLOAD_BLOCKED');
      server.onLookup = (_) async => null;
      server.onPost = (body) async => _response(body, ['APPLIED']);
      await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
      expect(server.posts, hasLength(1));
    });
  }
  test(
    'a 202 for a different reference must not mark a draft as applied',
    () async {
      await draft('one');
      server.onPost = (body) async => {
        ..._response(body, ['APPLIED']),
        'clientBatchId': 'not-my-batch',
      };
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect((await record('one'))['status'], isNot('APPLIED'));
    },
  );
  test('an identity-free lookup must not mark a draft as applied', () async {
    await draft('one');
    server.onPost = (_) async => throw const SocketException('response lost');
    await queue().pushReadyDrafts(operationId: 'op-1');
    server.onLookup = (_) async =>
        _response(server.posts.single, ['APPLIED'])..remove('clientBatchId');
    await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
    expect((await record('one'))['status'], isNot('APPLIED'));
  });
  test('switching workspace between lookups cancels replay', () async {
    await draft('one');
    server.onPost = (_) async => throw const SocketException('reply lost');
    await queue().pushReadyDrafts(operationId: 'op-1');
    server.onLookup = (_) async {
      await database.activateWorkspace(List.filled(64, 'b').join());
      return null;
    };
    server.onPost = (body) async => _response(body, ['APPLIED']);
    try {
      await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
    } on StateError {
      // A workspace change may explicitly cancel the action.
    }
    expect(server.posts, hasLength(1));
    expect(server.lookupOperations, hasLength(1));
    expect(await local.pendingUploads(), isEmpty);
  });
  test('stale background failure cannot block a corrected draft', () async {
    await draft('one');
    server.onPost = (_) async => throw const SocketException('reply lost');
    await queue().pushReadyDrafts(operationId: 'op-1');
    await draft('one', status: 'READY_TO_SYNC');
    server.onLookup = (_) async =>
        throw const CertificationV2UploadException(409, '');
    await queue().recoverOutstandingReceipts();
    expect((await record('one'))['status'], 'READY_TO_SYNC');
    expect(server.posts, hasLength(1));
  });
  test('push summary includes every outcome in one message', () {
    final message = uploadSummaryMessage(
      const CertificationV2QueueResult(
        submitted: 30,
        blocked: 10,
        corrections: 10,
        failed: 2,
        checked: 4,
      ),
    );
    for (final part in [
      '30 submitted',
      '10 blocked',
      '10 requiring correction',
      '2 awaiting confirmation',
      '4 checked',
      'View details',
    ]) {
      expect(message, contains(part));
    }
  });

  for (final count in [10, 11, 23]) {
    test(
      'one push splits $count applications into groups of up to ten',
      () async {
        final ids = {for (var i = 0; i < count; i++) 'item-$i'};
        for (final id in ids) {
          await draft(id);
        }
        server.onPost = (body) async => _response(
          body,
          List.filled((body['items'] as List).length, 'APPLIED'),
        );
        final result = await queue().pushReadyDrafts(operationId: 'op-1');
        final batches = server.posts.map((post) => post['items'] as List);
        expect(result.submitted, count);
        expect(batches.map((items) => items.length), [
          ...List.filled(count ~/ 10, 10),
          if (count % 10 != 0) count % 10,
        ]);
        expect(
          batches.expand((items) => items).map((item) => item['clientItemId']),
          unorderedEquals(ids),
        );
      },
    );
  }

  test(
    'manual Push excludes unedited corrections and rejected records',
    () async {
      for (final status in [
        'READY_TO_SYNC',
        'RETRY',
        'REJECTED',
        'NEEDS_CORRECTION',
      ]) {
        await draft(status, status: status);
      }
      for (final status in ['DRAFT', 'APPLIED', 'NEEDS_REVIEW']) {
        await draft(status, status: status);
      }
      await draft('other-op', operation: 'op-2', status: 'REJECTED');
      expect(await local.readyDraftCount(operationId: 'op-1'), 2);
      server.onPost = (body) async => _response(
        body,
        List.filled((body['items'] as List).length, 'APPLIED'),
      );
      final result = await queue().pushReadyDrafts(operationId: 'op-1');
      expect(result.submitted, 1);
      expect(result.blocked, 1);
      expect(
        (server.posts.single['items'] as List)
            .map((item) => item['clientItemId'])
            .toSet(),
        {'READY_TO_SYNC'},
      );
      expect((await record('DRAFT'))['status'], 'DRAFT');
      expect((await record('other-op'))['status'], 'REJECTED');
    },
  );

  for (final useRetry in [false, true]) {
    for (final outcome in ['found', 'missing', 'offline']) {
      test(
        'uncertain receipt lookup $outcome via ${useRetry ? "Retry" : "Push"}',
        () async {
          await draft('one');
          server.onPost = (_) async =>
              throw const SocketException('response lost');
          await queue().pushReadyDrafts(operationId: 'op-1');
          final original = server.posts.single;
          var lookups = 0;
          server.onLookup = (id) async {
            lookups++;
            expect(id, original['clientBatchId']);
            if (outcome == 'offline') {
              throw const SocketException('lookup offline');
            }
            return outcome == 'missing'
                ? null
                : _response(original, ['APPLIED']);
          };
          server.onPost = (body) async => _response(body, ['APPLIED']);
          if (useRetry) {
            await queue().runDraftAction(
              operationId: 'op-1',
              clientItemId: 'one',
            );
          } else {
            await queue().pushReadyDrafts(operationId: 'op-1');
          }
          expect(server.posts.length, outcome == 'missing' ? 2 : 1);
          expect(lookups, {'found': 1, 'missing': 3, 'offline': 5}[outcome]);
          expect(server.lookupOperations, everyElement('op-1'));
          if (outcome == 'missing') expect(server.posts.last, original);
          expect(
            (await record('one'))['status'],
            outcome == 'offline' ? 'AWAITING_CONFIRMATION' : 'APPLIED',
          );
        },
      );
    }
  }

  test(
    'one push recovers two legacy items after mixed failures and three misses',
    () async {
      await draft('one');
      await draft('two');
      server.onPost = (_) async =>
          throw const CertificationV2UploadException(401, '');
      await queue().pushReadyDrafts(operationId: 'op-1');
      final original = server.posts.single;
      // Simulate the older release with no HTTP code and overwritten draft errors.
      await local.saveUpload(
        clientBatchId: original['clientBatchId'],
        operationId: 'op-1',
        status: 'UPLOAD_BLOCKED',
      );
      for (final id in ['one', 'two']) {
        await local.updateDraftStatus(
          id,
          'AWAITING_CONFIRMATION',
          errorDetail:
              'Could not check upload receipt. No upload was resent. Press Retry confirmation or Push Data to check again. FormatException: Receipt lookup could not be confirmed; try again.',
        );
      }
      // One migrated draft has only the item ID to connect it to this batch.
      await (await database.database).update(
        DbConstants.certificationV2Drafts,
        {'client_batch_id': null},
        where: 'client_item_id = ?',
        whereArgs: ['two'],
      );
      var calls = 0;
      server.onLookup = (_) async {
        calls++;
        if (calls == 1) throw TimeoutException('slow');
        if (calls == 3) {
          throw const CertificationV2UploadException(503, 'unavailable');
        }
        return null;
      };
      server.onPost = (body) async => _response(body, ['APPLIED', 'APPLIED']);
      final result = await queue().pushReadyDrafts(operationId: 'op-1');
      expect(calls, 5);
      expect(server.posts, [original, original]);
      expect(result.submitted, 2);
      expect(result.blocked, 0);
      for (final id in ['one', 'two']) {
        expect((await record(id))['status'], 'APPLIED');
      }
    },
  );

  test(
    'legacy 401 survives inconclusive lookup and restart without premature replay',
    () async {
      await draft('one');
      server.onPost = (_) async =>
          throw const CertificationV2UploadException(401, '');
      await queue().pushReadyDrafts(operationId: 'op-1');
      final original = server.posts.single;
      await local.saveUpload(
        clientBatchId: original['clientBatchId'],
        operationId: 'op-1',
        status: 'UPLOAD_BLOCKED',
      );
      var calls = 0;
      server.onLookup = (_) async {
        if (++calls <= 3) throw const SocketException('offline');
        return null;
      };
      final result = await queue().pushReadyDrafts(operationId: 'op-1');
      expect(result.failed, 1);
      expect(result.blocked, 0);
      expect(uploadSummaryMessage(result), startsWith('Awaiting confirmation'));
      expect(
        (await record('one'))['error_detail'],
        isNot(contains('Exception')),
      );
      expect(server.posts, hasLength(1));
      server.onPost = (body) async => _response(body, ['APPLIED']);
      await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
      expect(server.posts, [original, original]);
    },
  );

  test('a delayed receipt is recovered without resending', () async {
    await draft('one');
    server.onPost = (_) async => throw const SocketException('response lost');
    await queue().pushReadyDrafts(operationId: 'op-1');
    final original = server.posts.single;
    var attempts = 0;
    server.onLookup = (_) async => ++attempts == 1
        ? null
        : _response(original, ['PENDING'], batch: 'PROCESSING');
    await queue(
      polls: 0,
    ).runDraftAction(operationId: 'op-1', clientItemId: 'one');
    expect(attempts, 2);
    expect(server.posts, hasLength(1));
    expect((await record('one'))['status'], 'PENDING');
  });

  test('receipt conflict does not resend the upload', () async {
    await draft('one');
    server.onPost = (_) async => throw const SocketException('response lost');
    await queue().pushReadyDrafts(operationId: 'op-1');
    server.onLookup = (_) async => throw const CertificationV2UploadException(
      409,
      '{"message":"Ambiguous reference"}',
    );
    await queue().pushReadyDrafts(operationId: 'op-1');
    expect(server.posts, hasLength(1));
    expect(
      (await record('one'))['error_detail'],
      contains('Ambiguous reference'),
    );
  });

  test(
    'startup checks saved receipts without resending missing uploads',
    () async {
      await draft('one');
      server.onPost = (_) async => throw const SocketException('response lost');
      await queue().pushReadyDrafts(operationId: 'op-1');
      await queue().recoverOutstandingReceipts();
      expect(server.posts, hasLength(1));
      expect((await record('one'))['status'], 'AWAITING_CONFIRMATION');
      final original = server.posts.single;
      server.onLookup = (_) async => _response(original, ['APPLIED']);
      await queue().recoverOutstandingReceipts();
      expect(server.posts, hasLength(1));
      expect((await record('one'))['status'], 'APPLIED');
    },
  );

  test('new uploads split by size and preserve their item IDs', () async {
    await draft('one');
    await draft('two');
    server.onPost = (body) async =>
        _response(body, List.filled((body['items'] as List).length, 'APPLIED'));
    final q = CertificationV2UploadQueue(
      local: local,
      upload: server,
      pollAttempts: 0,
      receiptRetryInterval: Duration.zero,
      maxBatchBytes: 1,
    );
    await q.pushReadyDrafts(operationId: 'op-1');
    expect(server.posts, hasLength(2));
    expect(
      server.posts
          .map((b) => (b['items'] as List).single['clientItemId'])
          .toSet(),
      {'one', 'two'},
    );
    expect(
      server.posts[0]['clientBatchId'],
      isNot(server.posts[1]['clientBatchId']),
    );
  });

  test('rejected item displays structured validation details', () async {
    await draft('one');
    server.onPost = (body) async {
      final response = _response(body, ['REJECTED']);
      (response['items'] as List).first['details'] = [
        {'field': 'farm', 'reason': 'Invalid boundary'},
      ];
      return response;
    };
    await queue().pushReadyDrafts(operationId: 'op-1');
    expect(
      (await record('one'))['error_detail'],
      contains('farm: Invalid boundary'),
    );
  });

  for (final status in [
    'PENDING',
    'CLASSIFIED',
    'WAITING_FOR_ACCOUNT',
    'FAILED',
  ]) {
    test('manual Push includes $status through its existing batch', () async {
      await draft('one');
      server.onPost = (body) async =>
          _response(body, [status], batch: 'RECEIVED');
      await queue(polls: 0).pushReadyDrafts(operationId: 'op-1');
      expect(await local.readyDraftCount(operationId: 'op-1'), 1);
      server.onGet = (_) async => _response(server.posts.single, ['APPLIED']);
      final result = await queue().pushReadyDrafts(operationId: 'op-1');
      expect(result.checked, 1);
      expect(server.posts, hasLength(1));
      expect((await record('one'))['status'], 'APPLIED');
    });
  }

  test(
    'manual status checking covers every legacy item in one accepted batch',
    () async {
      await draft('one');
      await draft('two');
      server.onPost = (body) async =>
          _response(body, ['PENDING', 'PENDING'], batch: 'RECEIVED');
      await queue(polls: 0).pushReadyDrafts(operationId: 'op-1');
      final db = await database.database;
      await db.update(DbConstants.certificationV2Drafts, {
        'client_batch_id': null,
      });
      server.onGet = (_) async => _response(server.posts.single, [
        'PENDING',
        'PENDING',
      ], batch: 'PROCESSING');
      final result = await queue().pushReadyDrafts(operationId: 'op-1');
      expect(result.checked, 2);
      expect(result.blocked, 0);
      expect(server.gets, hasLength(1));
      expect((await record('two'))['error_detail'], 'server explanation');
    },
  );

  test(
    'a failed recovery is not resubmitted in a new batch in the same push',
    () async {
      await draft('one');
      server.onPost = (_) async => throw const SocketException('offline');
      await queue().pushReadyDrafts(operationId: 'op-1');
      server.onPost = (_) async => throw const CertificationV2UploadException(
        400,
        '{"message":"Add photo"}',
      );
      final result = await queue().pushReadyDrafts(operationId: 'op-1');
      expect(server.posts, hasLength(2));
      expect(server.posts.first, server.posts.last);
      expect(result.corrections, 1);
      expect((await record('one'))['status'], 'NEEDS_CORRECTION');
    },
  );

  test(
    'missing references are reported instead of silently skipping processing records',
    () async {
      await draft('one', status: 'PENDING');
      expect(await local.readyDraftCount(operationId: 'op-1'), 1);
      final result = await queue().pushReadyDrafts(operationId: 'op-1');
      expect(result.blocked, 1);
      expect((await record('one'))['error_detail'], contains('support'));
      expect(server.posts, isEmpty);
    },
  );

  test(
    'request is durable before POST; restart retries the exact original body',
    () async {
      await draft('one');
      server.onPost = (body) async {
        final saved = (await local.pendingUploads()).single;
        expect(jsonDecode(saved['response_json'] as String)['_request'], body);
        expect((await record('one'))['status'], 'AWAITING_CONFIRMATION');
        throw const SocketException('reply lost');
      };
      expect((await queue().pushReadyDrafts(operationId: 'op-1')).failed, 1);
      final original = jsonEncode(server.posts.single);
      expect(await local.readyDraftCount(operationId: 'op-1'), 1);
      await database.close();
      // Reopen the actual SQLite file, not a memory fake.
      local = CertificationV2LocalRepository(database: database);
      server.onPost = (body) async => _response(body, ['APPLIED']);
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect(jsonEncode(server.posts.last), original);
      expect((await record('one'))['status'], 'APPLIED');
      expect(await local.readyDraftCount(operationId: 'op-1'), 0);
      expect(await local.pendingUploads(), isEmpty);
    },
  );

  test(
    'accepted upload with GET failure stays PENDING; next push only GETs',
    () async {
      await draft('one');
      server.onPost = (body) async =>
          _response(body, ['PENDING'], batch: 'RECEIVED');
      server.onGet = (_) async => throw const SocketException('offline');
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect((await record('one'))['status'], 'PENDING');
      expect(
        (await record('one'))['error_detail'],
        contains('last confirmed status'),
      );
      server.onGet = (_) async => _response(server.posts.single, ['APPLIED']);
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect(server.posts, hasLength(1));
      expect((await record('one'))['status'], 'APPLIED');
      expect((await record('one'))['error_detail'], isNull);
    },
  );

  test(
    'mixed item results use individual server statuses and messages',
    () async {
      for (final id in ['one', 'two', 'three']) {
        await draft(id);
      }
      server.onPost = (body) async => _response(body, [
        'APPLIED',
        'REJECTED',
        'NEEDS_REVIEW',
      ], batch: 'PARTIAL');
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect((await record('one'))['status'], 'APPLIED');
      expect((await record('two'))['status'], 'REJECTED');
      expect((await record('three'))['status'], 'NEEDS_REVIEW');
      expect((await record('two'))['error_detail'], 'server explanation');
      server.onGet = (_) async => _response(server.posts.single, [
        'APPLIED',
        'REJECTED',
        'APPLIED',
      ], batch: 'PARTIAL');
      await queue().pollProcessingBatches();
      expect((await record('three'))['status'], 'APPLIED');
      expect(server.posts, hasLength(1));
    },
  );

  test('FAILED batch does not invent a FAILED item status', () async {
    await draft('one');
    server.onPost = (body) async =>
        _response(body, ['PENDING'], batch: 'FAILED');
    await queue().pushReadyDrafts(operationId: 'op-1');
    expect((await record('one'))['status'], 'PENDING');
    server.onGet = (_) async => _response(server.posts.single, ['APPLIED']);
    await queue().pollProcessingBatches();
    expect((await record('one'))['status'], 'APPLIED');
  });

  for (final code in [400, 401, 403, 409, 500]) {
    test(
      'HTTP $code produces correction, blocked or uncertain state',
      () async {
        await draft('one');
        server.onPost = (_) async => throw CertificationV2UploadException(
          code,
          '{"message":"specific server issue"}',
        );
        await queue().pushReadyDrafts(operationId: 'op-1');
        expect(
          (await record('one'))['status'],
          code == 400
              ? 'NEEDS_CORRECTION'
              : [401, 403, 409].contains(code)
              ? 'UPLOAD_BLOCKED'
              : 'AWAITING_CONFIRMATION',
        );
        expect(
          (await record('one'))['error_detail'],
          contains('specific server issue'),
        );
        if (code != 400) {
          server.onPost = (body) async => _response(body, ['APPLIED']);
          await queue().pushReadyDrafts(operationId: 'op-1');
          expect(server.posts, hasLength([403, 409].contains(code) ? 1 : 2));
          expect(server.posts.last, server.posts.first);
        } else {
          expect(await local.pendingUploads(), isEmpty);
        }
      },
    );
  }

  test(
    'content conflicts block resubmission and retain the server explanation',
    () async {
      await draft('one');
      server.onPost = (_) async => throw const CertificationV2UploadException(
        409,
        '{"message":"ITEM_ALREADY_APPLIED: changed content"}',
      );
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect((await record('one'))['status'], 'UPLOAD_BLOCKED');
      expect(
        (await record('one'))['error_detail'],
        contains('ITEM_ALREADY_APPLIED'),
      );
    },
  );

  test(
    'background never POSTs uncertain uploads; manual recovery respects operation',
    () async {
      await draft('one');
      server.onPost = (_) async => throw const SocketException('offline');
      await queue().pushReadyDrafts(operationId: 'op-1');
      await queue().pollProcessingBatches();
      await queue().pushReadyDrafts(operationId: 'op-2');
      expect(server.posts, hasLength(1));
      expect(server.gets, isEmpty);
    },
  );

  test('overlapping pushes across instances submit one batch', () async {
    await draft('one');
    final entered = Completer<void>();
    final release = Completer<void>();
    server.onPost = (body) async {
      entered.complete();
      await release.future;
      return _response(body, ['APPLIED']);
    };
    final first = queue().pushReadyDrafts(operationId: 'op-1');
    await entered.future;
    final second = queue().pushReadyDrafts(operationId: 'op-1');
    release.complete();
    await Future.wait([first, second]);
    expect(server.posts, hasLength(1));
  });

  test(
    'warehouse recovery uses the warehouse endpoint and retained body',
    () async {
      await draft('one', type: 'WAREHOUSE_OWNER');
      server.onPost = (_) async => throw const SocketException('offline');
      await queue().pushReadyDrafts(operationId: 'op-1');
      server.onPost = (body) async => _response(body, ['APPLIED']);
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect(server.types, ['WAREHOUSE_OWNER', 'WAREHOUSE_OWNER']);
      expect(server.posts.first, server.posts.last);
    },
  );

  test(
    'status progressing before later GET failure keeps latest status/message',
    () async {
      await draft('one');
      server.onPost = (body) async =>
          _response(body, ['PENDING'], batch: 'RECEIVED');
      server.onGet = (_) async {
        if (server.gets.length == 1) {
          return _response(server.posts.single, [
            'CLASSIFIED',
          ], batch: 'PROCESSING');
        }
        throw const SocketException('offline');
      };
      await queue(polls: 2).pushReadyDrafts(operationId: 'op-1');
      expect((await record('one'))['status'], 'CLASSIFIED');
      expect(
        (await record('one'))['error_detail'],
        contains('last confirmed status'),
      );
    },
  );

  test(
    'missing server ID keeps the original request for safe recovery',
    () async {
      await draft('one');
      server.onPost = (_) async => {'status': 'RECEIVED'};
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect((await record('one'))['status'], 'AWAITING_CONFIRMATION');
      expect((await local.pendingUploads()).single['batch_id'], isNull);
    },
  );

  test('review records count as synced when clearing synced records', () async {
    await draft('one', status: 'APPLIED');
    await draft('two', status: 'NEEDS_REVIEW');
    expect(await local.activeSyncCount(), 0);
    expect(await local.purgeSyncedDrafts(), 2);
    expect(await local.loadDrafts(), isEmpty);
  });

  test(
    'old batch refresh cannot overwrite a corrected or newer draft',
    () async {
      await draft('one');
      server.onPost = (body) async =>
          _response(body, ['REJECTED'], batch: 'PARTIAL');
      await queue().pushReadyDrafts(operationId: 'op-1');
      final oldBody = server.posts.single;
      await draft('one'); // Editing deliberately clears the old upload binding.
      server.onGet = (_) async =>
          _response(oldBody, ['REJECTED'], batch: 'PARTIAL');
      await queue().pollProcessingBatches();
      expect((await record('one'))['status'], 'READY_TO_SYNC');
      server.onPost = (body) async => _response(body, ['APPLIED']);
      await queue().pushReadyDrafts(operationId: 'op-1');
      await queue().pollProcessingBatches();
      expect((await record('one'))['status'], 'APPLIED');
    },
  );

  test('card Upload submits only the selected ready application', () async {
    await draft('one');
    await draft('two');
    await draft('other-operation', operation: 'op-2');
    server.onPost = (body) async => _response(body, ['APPLIED']);
    await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
    expect(
      (server.posts.single['items'] as List).single['clientItemId'],
      'one',
    );
    expect((await record('one'))['status'], 'APPLIED');
    expect((await record('two'))['status'], 'READY_TO_SYNC');
    expect((await record('other-operation'))['status'], 'READY_TO_SYNC');
  });

  test(
    'card Retry confirmation reuses the entire batch and leaves new drafts alone',
    () async {
      await draft('one');
      await draft('two');
      server.onPost = (_) async => throw const SocketException('reply lost');
      await queue().pushReadyDrafts(operationId: 'op-1');
      final original = server.posts.single;
      await draft('unrelated');
      server.onPost = (body) async => _response(body, ['APPLIED', 'APPLIED']);
      await queue().runDraftAction(operationId: 'op-1', clientItemId: 'two');
      expect(server.posts.last, original);
      expect((await record('one'))['status'], 'APPLIED');
      expect((await record('two'))['status'], 'APPLIED');
      expect((await record('unrelated'))['status'], 'READY_TO_SYNC');
    },
  );

  test('card Check status only GETs its accepted batch', () async {
    await draft('one');
    server.onPost = (body) async =>
        _response(body, ['PENDING'], batch: 'RECEIVED');
    await queue(polls: 0).pushReadyDrafts(operationId: 'op-1');
    await draft('unrelated');
    server.onGet = (_) async => _response(server.posts.single, ['APPLIED']);
    await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
    expect(server.posts, hasLength(1));
    expect(server.gets, ['server-batch']);
    expect((await record('one'))['status'], 'APPLIED');
    expect((await record('unrelated'))['status'], 'READY_TO_SYNC');
  });

  for (final status in [
    'APPLIED',
    'NEEDS_REVIEW',
    'DRAFT',
    'REJECTED',
    'NEEDS_CORRECTION',
  ]) {
    test('stale card action never uploads a $status application', () async {
      await draft('one', status: status);
      await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
      expect(server.posts, isEmpty);
      expect(server.gets, isEmpty);
      expect((await record('one'))['status'], status);
    });
  }

  test(
    'card Check status with missing batch reference does not reupload',
    () async {
      await draft('one', status: 'PENDING');
      final result = await queue().runDraftAction(
        operationId: 'op-1',
        clientItemId: 'one',
      );
      expect(result.blocked, 1);
      expect(result.message, contains('support'));
      expect(server.posts, isEmpty);
    },
  );

  test(
    'card Check status failure keeps last server status and explains issue',
    () async {
      await draft('one');
      server.onPost = (body) async =>
          _response(body, ['PENDING'], batch: 'RECEIVED');
      await queue(polls: 0).pushReadyDrafts(operationId: 'op-1');
      final result = await queue().runDraftAction(
        operationId: 'op-1',
        clientItemId: 'one',
      );
      expect(result.failed, 1);
      expect((await record('one'))['status'], 'PENDING');
      expect(
        (await record('one'))['error_detail'],
        contains('Could not refresh'),
      );
      expect(server.posts, hasLength(1));
    },
  );

  for (final manual in [true, false]) {
    test(
      'legacy history restores exact current item without repost, manual=$manual',
      () async {
        await draft('one', status: 'RETRY');
        await draft('two', status: 'AWAITING_CONFIRMATION');
        server.history = [
          {
            'operationId': 'op-1',
            'id': 'known',
            'clientBatchId': 'old',
            'items': [
              {'clientItemId': 'one', 'status': 'APPLIED'},
              {'clientItemId': 'two', 'status': 'PENDING'},
            ],
          },
        ];
        final result = manual
            ? await queue().pushReadyDrafts(operationId: 'op-1')
            : await queue().runDraftAction(
                operationId: 'op-1',
                clientItemId: 'one',
              );
        expect(result.checked, manual ? 2 : 1);
        expect((await record('one'))['status'], 'APPLIED');
        expect(
          (await record('two'))['status'],
          manual ? 'PENDING' : 'AWAITING_CONFIRMATION',
        );
        expect(server.posts, isEmpty);
      },
    );
  }

  test('ambiguous history cannot create a fresh submission', () async {
    await draft('one', status: 'RETRY');
    server.history = [
      for (final id in ['a', 'b'])
        {
          'operationId': 'op-1',
          'id': id,
          'clientBatchId': id,
          'items': [
            {'clientItemId': 'one', 'status': 'APPLIED'},
          ],
        },
    ];
    expect((await queue().pushReadyDrafts(operationId: 'op-1')).blocked, 1);
    expect(server.posts, isEmpty);
    expect((await record('one'))['status'], 'RETRY');
  });

  test(
    '401 pauses later batches and manual retry replays only after three misses',
    () async {
      for (var i = 0; i < 11; i++) {
        await draft('item-$i');
      }
      server.onPost = (_) async =>
          throw const CertificationV2UploadException(401, 'expired');
      await queue().pushReadyDrafts(operationId: 'op-1');
      final original = server.posts.single;
      await queue().recoverOutstandingReceipts();
      expect(server.posts, hasLength(1));
      server.onPost = (body) async => _response(
        body,
        List.filled((body['items'] as List).length, 'APPLIED'),
      );
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect(server.lookupOperations, hasLength(3));
      expect(server.posts[1], original);
      expect(server.posts, hasLength(3));
    },
  );

  test('card retry for conflict preserves scope', () async {
    await draft('one');
    await draft('unrelated');
    server.onPost = (_) async => throw const CertificationV2UploadException(
      409,
      '{"message":"operation closed"}',
    );
    await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
    expect((await record('one'))['status'], 'UPLOAD_BLOCKED');
    final original = server.posts.single;
    server.onPost = (body) async => _response(body, ['APPLIED']);
    await queue().runDraftAction(operationId: 'op-1', clientItemId: 'one');
    expect(server.posts.last, original);
    expect(server.posts, hasLength(1));
    expect((await record('unrelated'))['status'], 'READY_TO_SYNC');
  });

  test(
    'missing item results keep checking the accepted batch without reupload',
    () async {
      await draft('one');
      server.onPost = (body) async => _response(body, []);
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect((await record('one'))['status'], 'PENDING');
      expect((await local.pendingUploads()).single['status'], 'FOLLOW_UP');
      server.onGet = (_) async => _response(server.posts.single, ['APPLIED']);
      await queue().pushReadyDrafts(operationId: 'op-1');
      expect(server.posts, hasLength(1));
      expect((await record('one'))['status'], 'APPLIED');
    },
  );

  test(
    'v14 upgrade adds attempt binding without losing existing drafts',
    () async {
      final db = await database.database;
      await draft('one', status: 'RETRY');
      await db.execute(
        'ALTER TABLE ${DbConstants.certificationV2Drafts} DROP COLUMN client_batch_id',
      );
      await DatabaseMigrations.onUpgrade(db, 14, 15);
      expect((await record('one'))['status'], 'RETRY');
      final columns = await db.rawQuery(
        'PRAGMA table_info(${DbConstants.certificationV2Drafts})',
      );
      expect(
        columns.any((column) => column['name'] == 'client_batch_id'),
        isTrue,
      );
    },
  );

  testWidgets(
    'badges reflect server statuses and distinguish local upload issues',
    (tester) async {
      for (final entry in {
        'APPLIED': 'Synced',
        'PENDING': 'Processing',
        'CLASSIFIED': 'Processing',
        'WAITING_FOR_ACCOUNT': 'Waiting for account',
        'REJECTED': 'Rejected',
        'NEEDS_REVIEW': 'Synced',
        'FAILED': 'Processing issue',
        'RETRY': 'Upload interrupted',
        'AWAITING_CONFIRMATION': 'Awaiting confirmation',
        'UPLOAD_BLOCKED': 'Upload blocked',
        'FUTURE_STATUS': 'FUTURE STATUS',
      }.entries) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CertificationDraftStatusBadge(status: entry.key),
            ),
          ),
        );
        expect(find.text(entry.value), findsOneWidget);
      }
    },
  );
}

Map<String, dynamic> _response(
  Map<String, dynamic> request,
  List<String> statuses, {
  String batch = 'PROCESSED',
}) => {
  'id': 'server-batch',
  'clientBatchId': request['clientBatchId'],
  'operationId': request['operationId'],
  'status': batch,
  'items': [
    for (var i = 0; i < statuses.length; i++)
      {
        'clientItemId': (request['items'] as List)[i]['clientItemId'],
        'status': statuses[i],
        'errorDetail': statuses[i] == 'APPLIED' ? null : 'server explanation',
      },
  ],
};

class _Session extends SecureStorageService {
  int refreshes = 0;
  @override
  Future<String?> getUserId() async => 'me';
  @override
  Future<String?> ensureValidToken() async => 'old';
  @override
  Future<String?> forceRefreshToken() async {
    refreshes++;
    return 'new';
  }
}

class _Server extends CertificationV2UploadRepository {
  List<Map<String, dynamic>> history = [];
  @override
  Future<List<Map<String, dynamic>>> uploadHistory(String operationId) async =>
      history;
  Future<Map<String, dynamic>?> Function(String) onLookup = (_) async => null;
  final lookupOperations = <String?>[];

  @override
  Future<Map<String, dynamic>?> lookupByClientBatchId(
    String id, {
    String? operationId,
  }) {
    lookupOperations.add(operationId);
    return onLookup(id);
  }

  final posts = <Map<String, dynamic>>[];
  final types = <String>[];
  final gets = <String>[];
  late Future<Map<String, dynamic>> Function(Map<String, dynamic>) onPost;
  Future<Map<String, dynamic>> Function(String) onGet = (_) async =>
      throw const SocketException('GET unavailable');

  Future<Map<String, dynamic>> _submit(String type, Map<String, dynamic> body) {
    types.add(type);
    posts.add(jsonDecode(jsonEncode(body)) as Map<String, dynamic>);
    return onPost(body);
  }

  @override
  Future<Map<String, dynamic>> submitProducer(Map<String, dynamic> batch) =>
      _submit('PRODUCER', batch);
  @override
  Future<Map<String, dynamic>> submitWarehouse(Map<String, dynamic> batch) =>
      _submit('WAREHOUSE_OWNER', batch);
  @override
  Future<Map<String, dynamic>> status(String batchId) {
    gets.add(batchId);
    return onGet(batchId);
  }
}

class _NoToken extends _Session {
  @override
  Future<String?> ensureValidToken() async => null;
  @override
  Future<String?> forceRefreshToken() async => null;
}

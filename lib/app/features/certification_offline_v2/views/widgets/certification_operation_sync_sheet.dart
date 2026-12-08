import 'package:copramis_tool/app/core/services/storage/secure_storage_service.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/models/offline_operation.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_local_repository.dart';
import 'package:copramis_tool/app/features/certification_offline_v2/repositories/certification_v2_sync_repository.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Notifies dashboard surfaces after the active operation changes.
final certificationOperationChanged = ValueNotifier<int>(0);

Future<String?> showCertificationOperationSyncSheet(BuildContext context) {
  return showCustomBottomSheet<String>(
    context: context,
    child: const _CertificationOperationSyncSheet(),
  );
}

class _CertificationOperationSyncSheet extends StatefulWidget {
  const _CertificationOperationSyncSheet();

  @override
  State<_CertificationOperationSyncSheet> createState() =>
      _CertificationOperationSyncSheetState();
}

class _CertificationOperationSyncSheetState
    extends State<_CertificationOperationSyncSheet> {
  final _repository = CertificationV2SyncRepository();
  final _localRepository = CertificationV2LocalRepository();
  final _storage = SecureStorageService();
  List<OfflineOperation> _operations = const [];
  String? _selectedId;
  String? _savedOperationId;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final savedId = await _storage.getSelectedCertificationOperationId();
      final cached = await _localRepository.loadOperations();
      if (!mounted) return;
      setState(() {
        _operations = cached
            .where((operation) => operation.isAvailable)
            .toList();
        _savedOperationId = savedId;
        _selectedId = _selectedFor(cached, savedId);
      });

      // Keep the sheet in its loading state while the initial server lookup is
      // happening. This prevents a first-time user from seeing a misleading
      // empty state before assigned operations arrive.
      await _refreshAssignments();
    } catch (_) {
      if (mounted && _operations.isEmpty) {
        setState(() => _error = 'Unable to load your operations.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _selectedFor(List<OfflineOperation> operations, String? savedId) =>
      operations.any((item) => item.id == savedId)
      ? savedId
      : operations.length == 1
      ? operations.single.id
      : null;

  Future<void> _refreshAssignments() async {
    try {
      final operations = await _repository.loadOperations();
      final savedId = await _storage.getSelectedCertificationOperationId();
      if (!mounted) return;
      final active =
          operations.where((operation) => operation.isAvailable).toList()
            ..sort((left, right) => left.name.compareTo(right.name));
      setState(() {
        _operations = active;
        _savedOperationId = savedId;
        _selectedId = _selectedFor(active, savedId);
      });
    } on CertificationV2SyncException catch (error) {
      if (mounted && _operations.isEmpty) {
        setState(() => _error = _messageFor(error));
      }
    } catch (_) {
      if (mounted && _operations.isEmpty) {
        setState(() => _error = 'Unable to load your operations.');
      }
    }
  }

  Future<void> _select(OfflineOperation operation) async {
    // Re-selecting the active operation should only dismiss the sheet. It must
    // not clear the dashboard and reload the exact same local records.
    if (operation.id == _savedOperationId) {
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() => _selectedId = operation.id);
    await _storage.saveSelectedCertificationOperationId(operation.id);
    _savedOperationId = operation.id;
    certificationOperationChanged.value++;
    if (mounted) Navigator.pop(context, operation.name);
  }

  String _messageFor(CertificationV2SyncException error) {
    if (error.statusCode == 401 || error.statusCode == 403) {
      return 'Your account cannot use these offline operations.';
    }
    return 'Unable to load operations. Please try again.';
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Select operation',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose the operation you are working on.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary, height: 1.35),
          ),
          const SizedBox(height: 18),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_error != null)
            _Error(message: _error!, onRetry: _load)
          else if (_operations.isEmpty)
            const _Empty()
          else ...[
            const SizedBox(height: 10),
            Flexible(
              child: RadioGroup<String>(
                groupValue: _selectedId,
                onChanged: (operationId) {
                  if (operationId == null) return;
                  _select(
                    _operations.firstWhere(
                      (operation) => operation.id == operationId,
                    ),
                  );
                },
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _operations.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 12),
                  itemBuilder: (_, index) {
                    final operation = _operations[index];
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _select(operation),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 15,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .05),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 25,
                                    height: 25,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: .12,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        color: AppColors.primaryDark,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          operation.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${_typeLabel(operation)} • ${operation.wardIds.length} wards',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Radio<String>(value: operation.id),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  String _typeLabel(OfflineOperation operation) =>
      operation.registrationType == OfflineRegistrationType.producer
      ? 'Producer'
      : 'Warehouse Owner';
}

class _Error extends StatelessWidget {
  const _Error({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          size: 42,
          color: AppTheme.textSecondary,
        ),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 28),
    child: Center(
      child: Text(
        'No active offline operations are assigned to your account.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppTheme.textSecondary),
      ),
    ),
  );
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';
import '../../providers/dashboard_providers.dart';

/// Shows the grower detail bottom sheet
void showGrowerDetailSheet(BuildContext context, GrowerSummary grower) {
  showCustomBottomSheet(
    context: context,
    isScrollControlled: true,
    child: GrowerDetailSheet(grower: grower),
  );
}

/// Bottom sheet displaying full grower registration details
class GrowerDetailSheet extends ConsumerWidget {
  final GrowerSummary grower;

  const GrowerDetailSheet({super.key, required this.grower});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailsAsync = ref.watch(growerDetailsProvider(grower.id));

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: detailsAsync.when(
        data: (details) {
          if (details == null) {
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('Grower not found')),
            );
          }
          return _buildContent(context, details);
        },
        loading: () => const Padding(
          padding: EdgeInsets.all(48),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, st) => Padding(
          padding: const EdgeInsets.all(32),
          child: Center(child: Text('Error loading details: $e')),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, Map<String, dynamic> details) {
    final farms = details['farms'] as List? ?? [];
    final documents = details['documents'] as List? ?? [];
    final dynamicFields = details['dynamic_fields'] as List? ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          _buildHeader(context, details),
          const SizedBox(height: 24),

          // Profile Section
          _buildSectionTitle('Personal Information', Icons.person_outline),
          const SizedBox(height: 12),
          _buildProfileCard(details),
          const SizedBox(height: 20),

          // Farms Section
          _buildSectionTitle('Farms (${farms.length})', Icons.grass_outlined),
          const SizedBox(height: 12),
          ...farms.asMap().entries.map(
            (entry) => _buildFarmCard(entry.key + 1, entry.value),
          ),

          // Documents Section
          if (documents.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildSectionTitle(
              'Documents (${documents.length})',
              Icons.description_outlined,
            ),
            const SizedBox(height: 12),
            ...documents.map(_buildDocumentRow),
          ],

          // Dynamic Fields Section
          if (dynamicFields.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildSectionTitle('Additional Info', Icons.assignment_outlined),
            const SizedBox(height: 12),
            _buildDynamicFieldsCard(dynamicFields),
          ],

          // Registration Meta
          const SizedBox(height: 20),
          _buildSectionTitle('Registration Info', Icons.info_outline),
          const SizedBox(height: 12),
          _buildMetaCard(details),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────

  Widget _buildHeader(BuildContext context, Map<String, dynamic> details) {
    final syncStatus = details['sync_status'] as String? ?? 'PENDING';

    return Row(
      children: [
        // Avatar
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primary.withValues(alpha: 0.8),
                AppTheme.primary,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              grower.initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Name & status
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                grower.fullName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              _buildSyncBadge(syncStatus),
            ],
          ),
        ),
        // Edit button shown only for PENDING registrations
        if (grower.syncStatus == 'PENDING')
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            color: AppTheme.primary,
            tooltip: 'Edit registration',
            onPressed: () {
              Navigator.of(context).pop();
              context.push(Routes.growerRegistration, extra: grower.id);
            },
          ),
      ],
    );
  }

  Widget _buildSyncBadge(String syncStatus) {
    final isSynced = syncStatus == 'SYNCED';
    final isSyncing = syncStatus == 'SYNCING';
    final isError = syncStatus == 'ERROR';

    final Color color;
    final IconData icon;
    final String label;

    if (isSynced) {
      color = AppColors.success;
      icon = Icons.check_circle;
      label = 'Synced';
    } else if (isSyncing) {
      color = AppColors.primary;
      icon = Icons.sync;
      label = 'Syncing';
    } else if (isError) {
      color = AppColors.destructive;
      icon = Icons.error_outline;
      label = 'Failed';
    } else {
      // PENDING
      color = AppTheme.warning;
      icon = Icons.cloud_upload_outlined;
      label = 'Pending Sync';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Section Title ───────────────────────────────────────

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  // ─── Profile Card ────────────────────────────────────────

  Widget _buildProfileCard(Map<String, dynamic> details) {
    final address = (details['address'] as String?)?.trim() ?? '';
    final villageName = (details['village_name'] as String?)?.trim() ?? '';
    final wardName = (details['ward_name'] as String?)?.trim() ?? '';
    final email = (details['email'] as String?)?.trim() ?? '';
    final idNumber = (details['id_number'] as String?)?.trim() ?? '';

    return _CardContainer(
      child: Column(
        children: [
          _DetailRow(
            label: 'Phone',
            value: details['phone_number'] as String? ?? '-',
            icon: Icons.phone_outlined,
          ),
          if (email.isNotEmpty)
            _DetailRow(
              label: 'Email',
              value: email,
              icon: Icons.email_outlined,
            ),
          _DetailRow(
            label: 'Village',
            value: villageName.isNotEmpty ? villageName : '-',
            icon: Icons.location_on_outlined,
          ),
          _DetailRow(
            label: 'Ward',
            value: wardName.isNotEmpty ? wardName : '-',
            icon: Icons.map_outlined,
          ),
          if (address.isNotEmpty)
            _DetailRow(
              label: 'Address',
              value: address,
              icon: Icons.home_outlined,
            ),
          if (idNumber.isNotEmpty)
            _DetailRow(
              label: 'ID Number',
              value: idNumber,
              icon: Icons.badge_outlined,
            ),
        ],
      ),
    );
  }

  // ─── Farm Card ───────────────────────────────────────────

  Widget _buildFarmCard(int index, dynamic farmData) {
    final farm = farmData as Map<String, dynamic>;
    final boundaryPoints = _parseBoundaryPoints(farm['boundary_points']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.green.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Farm header
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '$index',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.green.shade700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Farm $index',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.green.shade800,
                  ),
                ),
              ),
              // Size badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${farm['farm_size'] ?? 0} ${farm['size_unit'] ?? 'Acres'}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.green.shade700,
                  ),
                ),
              ),
            ],
          ),
          // Farm location rows
          if ((farm['farm_location'] as String?)?.trim().isNotEmpty == true ||
              (farm['village_name'] as String?)?.trim().isNotEmpty == true ||
              (farm['ward_name'] as String?)?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 8),
            if ((farm['farm_location'] as String?)?.trim().isNotEmpty == true)
              _buildFarmLocationRow(
                Icons.place_outlined,
                'Location',
                farm['farm_location'] as String,
              ),
            if ((farm['village_name'] as String?)?.trim().isNotEmpty == true)
              _buildFarmLocationRow(
                Icons.location_on_outlined,
                'Village',
                farm['village_name'] as String,
              ),
            if ((farm['ward_name'] as String?)?.trim().isNotEmpty == true)
              _buildFarmLocationRow(
                Icons.map_outlined,
                'Ward',
                farm['ward_name'] as String,
              ),
          ],
          const SizedBox(height: 12),
          // Farm details grid
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              if (farm['cultivated_area'] != null &&
                  (farm['cultivated_area'] as num) > 0)
                _FarmDetail(
                  label: 'Cultivated',
                  value: '${farm['cultivated_area']}',
                ),
              if (farm['land_ownership'] != null &&
                  (farm['land_ownership'] as String).isNotEmpty)
                _FarmDetail(
                  label: 'Ownership',
                  value: farm['land_ownership'] as String,
                ),
              if (farm['current_land_use'] != null &&
                  (farm['current_land_use'] as String).isNotEmpty)
                _FarmDetail(
                  label: 'Land Use',
                  value: farm['current_land_use'] as String,
                ),
              if (farm['soil_type'] != null &&
                  (farm['soil_type'] as String).isNotEmpty)
                _FarmDetail(label: 'Soil', value: farm['soil_type'] as String),
              if (farm['farming_type'] != null &&
                  (farm['farming_type'] as String).isNotEmpty)
                _FarmDetail(
                  label: 'Farming',
                  value: farm['farming_type'] as String,
                ),
              _FarmDetail(
                label: 'Soil Tested',
                value: farm['soil_tested'] == 1 ? 'Yes' : 'No',
              ),
              if (boundaryPoints > 0)
                _FarmDetail(label: 'Boundary', value: '$boundaryPoints points'),
            ],
          ),
        ],
      ),
    );
  }

  int _parseBoundaryPoints(dynamic data) {
    if (data == null) return 0;
    try {
      if (data is String && data.isNotEmpty) {
        final list = jsonDecode(data) as List;
        return list.length;
      }
    } catch (_) {
      // ignore
    }
    return 0;
  }

  Widget _buildFarmLocationRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 13, color: Colors.green.shade600),
          const SizedBox(width: 4),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.green.shade800,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Document Row ────────────────────────────────────────

  Widget _buildDocumentRow(dynamic docData) {
    final doc = docData as Map<String, dynamic>;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            Icons.insert_drive_file_outlined,
            size: 18,
            color: Colors.grey.shade500,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              doc['file_name'] as String? ?? 'Document',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Dynamic Fields ──────────────────────────────────────

  Widget _buildDynamicFieldsCard(List<dynamic> fields) {
    return _CardContainer(
      child: Column(
        children: fields.map((field) {
          final f = field as Map<String, dynamic>;
          final fieldType = (f['field_type'] as String? ?? '').toUpperCase();
          final label =
              f['field_name'] as String? ?? f['field_id'] as String? ?? '';
          final value = f['field_value'] as String? ?? '';

          if (fieldType == 'DOCUMENT' || fieldType == 'FILE') {
            // field_value may be stored as full JSON (e.g. from camera/file
            // fields saved via _convertDynamicFieldsToDbList).  Extract the
            // raw base64 payload so _FileFieldRow can detect the file type
            // correctly from magic bytes.
            String base64ForDisplay = value;
            if (value.startsWith('{')) {
              try {
                final decoded = jsonDecode(value) as Map<String, dynamic>;
                base64ForDisplay = decoded['base64'] as String? ?? value;
              } catch (_) {}
            }
            return _FileFieldRow(label: label, base64Value: base64ForDisplay);
          }

          return _DetailRow(
            label: label,
            value: value.isNotEmpty ? value : '-',
            icon: _iconForFieldType(fieldType),
          );
        }).toList(),
      ),
    );
  }

  IconData _iconForFieldType(String fieldType) {
    switch (fieldType) {
      case 'NUMBER':
        return Icons.numbers;
      case 'DATE':
        return Icons.calendar_today_outlined;
      case 'DROPDOWN':
      case 'SELECT':
        return Icons.arrow_drop_down_circle_outlined;
      case 'CHECKBOX':
        return Icons.check_box_outlined;
      case 'TEXTAREA':
        return Icons.notes_outlined;
      default:
        return Icons.text_fields;
    }
  }

  // ─── Meta Info Card ──────────────────────────────────────

  Widget _buildMetaCard(Map<String, dynamic> details) {
    return _CardContainer(
      child: Column(
        children: [
          _DetailRow(
            label: 'Registered',
            value: _formatDateTime(details['created_at'] as String? ?? ''),
            icon: Icons.calendar_today_outlined,
          ),
          if (details['local_id'] != null)
            _DetailRow(
              label: 'Local ID',
              value: _truncateId(details['local_id'] as String),
              icon: Icons.fingerprint,
            ),
          if (details['session_id'] != null)
            _DetailRow(
              label: 'Session',
              value: _truncateId(details['session_id'] as String),
              icon: Icons.folder_outlined,
            ),
        ],
      ),
    );
  }

  String _formatDateTime(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final h = date.hour.toString().padLeft(2, '0');
      final m = date.minute.toString().padLeft(2, '0');
      return '${date.day} ${months[date.month - 1]} ${date.year}, $h:$m';
    } catch (_) {
      return dateStr;
    }
  }

  String _truncateId(String id) {
    if (id.length > 12) return '${id.substring(0, 12)}...';
    return id;
  }
}

// ═══════════════════════════════════════════════════════════
// Shared sub-widgets
// ═══════════════════════════════════════════════════════════

/// Container card with subtle styling
class _CardContainer extends StatelessWidget {
  final Widget child;
  const _CardContainer({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
      ),
      child: child,
    );
  }
}

/// A labeled detail row with icon
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade400),
          const SizedBox(width: 10),
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// File field row widget
// ═══════════════════════════════════════════════════════════

/// Displays a file-type dynamic field with preview / open support.
/// [base64Value] is the raw base64 string stored in grower_dynamic_fields.field_value.
class _FileFieldRow extends StatefulWidget {
  final String label;
  final String base64Value;

  const _FileFieldRow({required this.label, required this.base64Value});

  @override
  State<_FileFieldRow> createState() => _FileFieldRowState();
}

class _FileFieldRowState extends State<_FileFieldRow> {
  Uint8List? _imageBytes;

  // Detected from base64 prefix — no decoding needed
  late final String _extension;
  late final bool _isImage;
  late final int _approxBytes;

  @override
  void initState() {
    super.initState();
    _detectType();
  }

  void _detectType() {
    final raw = widget.base64Value.trim();
    // Detect common file types from their base64-encoded magic bytes prefix
    if (raw.startsWith('/9j/')) {
      _extension = 'jpg';
      _isImage = true;
    } else if (raw.startsWith('iVBORw0K')) {
      _extension = 'png';
      _isImage = true;
    } else if (raw.startsWith('R0lGOD')) {
      _extension = 'gif';
      _isImage = true;
    } else if (raw.startsWith('JVBER')) {
      _extension = 'pdf';
      _isImage = false;
    } else if (raw.startsWith('UEsDB')) {
      // ZIP-based: docx / xlsx / pptx
      _extension = 'docx';
      _isImage = false;
    } else if (raw.startsWith('0M8R4K')) {
      // OLE2 compound doc (old .doc / .xls)
      _extension = 'doc';
      _isImage = false;
    } else {
      _extension = 'bin';
      _isImage = false;
    }
    // Approximate byte size: base64 chars * 3/4
    _approxBytes = (raw.length * 3) ~/ 4;
  }

  Future<void> _loadImageBytes() async {
    if (_imageBytes != null) return;
    try {
      _imageBytes = base64Decode(widget.base64Value.trim());
    } catch (_) {}
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final raw = widget.base64Value.trim();
    if (raw.isEmpty) {
      return _DetailRow(
        label: widget.label,
        value: '-',
        icon: Icons.attach_file_outlined,
      );
    }

    final safeLabel = widget.label
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim()
        .replaceAll(' ', '_');
    final displayName =
        '${safeLabel.isNotEmpty ? safeLabel : 'attachment'}.$_extension';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.attach_file_outlined,
                size: 16,
                color: Colors.grey.shade400,
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 80,
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isImage
                              ? Icons.image_outlined
                              : Icons.insert_drive_file_outlined,
                          size: 14,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _formatSize(_approxBytes),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ActionChip(
                    icon: Icons.visibility_outlined,
                    label: 'Preview',
                    color: AppTheme.primary,
                    onTap: () async {
                      if (_isImage) await _loadImageBytes();
                      if (context.mounted) {
                        showCustomBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          child: _FilePreviewSheet(
                            label: widget.label,
                            displayName: displayName,
                            extension: _extension,
                            approxBytes: _approxBytes,
                            isImage: _isImage,
                            imageBytes: _imageBytes,
                            base64Value: widget.base64Value,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet that previews any file — images inline, documents with an open button.
class _FilePreviewSheet extends StatefulWidget {
  final String label;
  final String displayName;
  final String extension;
  final int approxBytes;
  final bool isImage;
  final Uint8List? imageBytes;
  final String base64Value;

  const _FilePreviewSheet({
    required this.label,
    required this.displayName,
    required this.extension,
    required this.approxBytes,
    required this.isImage,
    required this.imageBytes,
    required this.base64Value,
  });

  @override
  State<_FilePreviewSheet> createState() => _FilePreviewSheetState();
}

class _FilePreviewSheetState extends State<_FilePreviewSheet> {
  bool _isOpening = false;

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  IconData _iconForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'doc':
      case 'docx':
        return Icons.description_outlined;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart_outlined;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
        return Icons.image_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Color _colorForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Colors.red.shade600;
      case 'doc':
      case 'docx':
        return Colors.blue.shade600;
      case 'xls':
      case 'xlsx':
        return Colors.green.shade600;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
        return AppTheme.primary;
      default:
        return Colors.grey.shade600;
    }
  }

  Future<void> _openFile() async {
    final raw = widget.base64Value.trim();
    if (raw.isEmpty) return;
    setState(() => _isOpening = true);
    try {
      final bytes = base64Decode(raw);
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/${widget.displayName}');
      await file.writeAsBytes(bytes);
      await OpenFile.open(file.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unable to open file: $e')));
      }
    } finally {
      if (mounted) setState(() => _isOpening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fileColor = _colorForExtension(widget.extension);
    final fileIcon = _iconForExtension(widget.extension);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Icon(fileIcon, size: 20, color: fileColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Image content
            if (widget.isImage && widget.imageBytes != null)
              Flexible(
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      widget.imageBytes!,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              )
            else ...[
              // Document info card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: fileColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: fileColor.withValues(alpha: 0.2)),
                ),
                child: Column(
                  children: [
                    Icon(fileIcon, size: 56, color: fileColor),
                    const SizedBox(height: 12),
                    Text(
                      widget.displayName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.extension.toUpperCase()}  •  ${_formatSize(widget.approxBytes)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'In-app preview is not available for this file type.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Open button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isOpening ? null : _openFile,
                  icon: _isOpening
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.open_in_new, size: 18),
                  label: Text(_isOpening ? 'Opening…' : 'Open with App'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: fileColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Small tappable chip used inside _FileFieldRow
class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small farm detail chip
class _FarmDetail extends StatelessWidget {
  final String label;
  final String value;

  const _FarmDetail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Colors.green.shade800,
          ),
        ),
      ],
    );
  }
}

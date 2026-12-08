import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class CertificationDraftDetailSection {
  const CertificationDraftDetailSection(this.title, this.rows);

  final String title;
  final List<MapEntry<String, String>> rows;
}

class CertificationDraftDetailSectionView extends StatelessWidget {
  const CertificationDraftDetailSectionView({required this.section, super.key});

  final CertificationDraftDetailSection section;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        section.title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 10),
      ...section.rows.map(
        (detail) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  detail.key,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  detail.value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

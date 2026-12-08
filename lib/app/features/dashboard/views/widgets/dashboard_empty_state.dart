import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Dashboard Empty State Widget
/// Shows when no profiles are registered for the active service.
class DashboardEmptyState extends StatelessWidget {
  const DashboardEmptyState({
    super.key,
    this.subjectPlural,
    this.canRegister = true,
  });

  final String? subjectPlural;
  final bool canRegister;

  @override
  Widget build(BuildContext context) {
    final normalizedSubject = subjectPlural?.toLowerCase();

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            'assets/svg/wallet_icon_profile_emptyarticles.svg',
            width: 80,
            height: 80,
            colorFilter: ColorFilter.mode(
              Colors.grey.shade300,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            canRegister
                ? 'No $normalizedSubject registered yet'
                : 'No registration service available',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            canRegister
                ? 'Tap the button below to start\nregistering $normalizedSubject'
                : 'Sync reference data before starting\nnew registrations',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }
}

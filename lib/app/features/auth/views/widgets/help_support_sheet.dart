import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

enum ContactType { phone, email, whatsapp }

extension ContactTypeText on ContactType {
  String get sectionTitle {
    switch (this) {
      case ContactType.phone:
        return 'Toll Free Number';
      case ContactType.email:
        return 'Email';
      case ContactType.whatsapp:
        return 'WhatsApp';
    }
  }

  String get buttonLabel {
    switch (this) {
      case ContactType.phone:
        return 'Copy Number';
      case ContactType.email:
        return 'Copy Email';
      case ContactType.whatsapp:
        return 'Chat With Us';
    }
  }

  IconData get icon {
    switch (this) {
      case ContactType.phone:
        return Icons.phone;
      case ContactType.email:
        return Icons.email;
      case ContactType.whatsapp:
        return Icons.chat;
    }
  }
}

class ContactInfo {
  const ContactInfo({
    required this.type,
    required this.value,
    required this.displayValue,
  });

  final ContactType type;
  final String value;
  final String displayValue;

  static const phone = ContactInfo(
    type: ContactType.phone,
    value: '0800117777',
    displayValue: '0800 117 777',
  );

  static const email = ContactInfo(
    type: ContactType.email,
    value: 'info@copra.go.tz',
    displayValue: 'info@copra.go.tz',
  );

  static const whatsapp = ContactInfo(
    type: ContactType.whatsapp,
    value: 'coming_soon',
    displayValue: 'Coming Soon',
  );

  static const all = [phone, email, whatsapp];
}

class HelpSupportSheet extends StatefulWidget {
  const HelpSupportSheet({super.key});

  @override
  State<HelpSupportSheet> createState() => _HelpSupportSheetState();
}

class _HelpSupportSheetState extends State<HelpSupportSheet>
    with SingleTickerProviderStateMixin {
  ContactType _selectedContact = ContactType.phone;
  late final AnimationController _animationController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _handleAction() async {
    final selected = ContactInfo.all.firstWhere(
      (info) => info.type == _selectedContact,
    );

    if (_selectedContact == ContactType.whatsapp) {
      _showSnackBar('WhatsApp support feature coming soon!');
      return;
    }

    await Clipboard.setData(ClipboardData(text: selected.value));
    _showSnackBar('${selected.displayValue} copied');
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppTheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = ContactInfo.all.firstWhere(
      (info) => info.type == _selectedContact,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Contact and Support',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 32),
          for (final contactInfo in ContactInfo.all) ...[
            Text(
              contactInfo.type.sectionTitle,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _ContactOptionCard(
              contactInfo: contactInfo,
              isSelected: _selectedContact == contactInfo.type,
              onTap: () => setState(() {
                _selectedContact = contactInfo.type;
              }),
            ),
            const SizedBox(height: 20),
          ],
          const SizedBox(height: 84),
          SlideTransition(
            position: _slideAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SharedButton(
                onPressed: _handleAction,
                label: Text(
                  selected.type.buttonLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                leadingIcon: Icon(selected.type.icon),
                color: AppTheme.primary,
                height: 56,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _ContactOptionCard extends StatelessWidget {
  const _ContactOptionCard({
    required this.contactInfo,
    required this.isSelected,
    required this.onTap,
  });

  final ContactInfo contactInfo;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: 0.15)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              contactInfo.type.icon,
              color: isSelected ? primaryColor : Colors.grey.shade700,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                contactInfo.displayValue,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: primaryColor, size: 24),
          ],
        ),
      ),
    );
  }
}

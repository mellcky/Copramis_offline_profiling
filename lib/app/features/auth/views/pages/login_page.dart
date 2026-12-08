import 'dart:async';

import 'package:copramis_tool/app/core/config/environment_config.dart';
import 'package:copramis_tool/app/core/providers/app_mode_provider.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/features/auth/providers/auth_provider.dart';
import 'package:copramis_tool/app/features/auth/controllers/login_controller.dart';
import 'package:copramis_tool/app/features/auth/views/widgets/help_support_sheet.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:copramis_tool/app/shared/widgets/forms/custom_text_field.dart';
import 'package:copramis_tool/app/core/utils/mixins/keyboard_mixin.dart';
import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:copramis_tool/app/shared/widgets/modals/modal_sheet.dart';
import 'package:copramis_tool/app/shared/widgets/modals/access_denied_bottom_sheet.dart';
import 'package:copramis_tool/app/core/utils/validators/username_validator.dart';
import 'package:copramis_tool/app/core/utils/validators/password_validator.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Agent Login Page
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.showSessionExpiredMessage = false});

  final bool showSessionExpiredMessage;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> with KeyboardMixin {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.showSessionExpiredMessage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Session expired'),
            content: const Text(
              'You were logged out due to inactivity. Please sign in again.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleAuthenticated() async {
    if (EnvironmentConfig.isPortalRealm) {
      await ref.read(appModeProvider.notifier).setMode(AppMode.growerPremise);
      if (!mounted) return;
      context.go(Routes.dashboard);
      return;
    }

    final hasSavedMode = await ref
        .read(appModeProvider.notifier)
        .hasSavedMode();
    if (!mounted) return;

    if (!hasSavedMode) {
      context.go(Routes.workspaceSelection);
      return;
    }

    final mode = await ref.read(appModeProvider.future);
    if (!mounted) return;
    context.go(
      mode == AppMode.stockTraceability
          ? Routes.stockDashboard
          : Routes.dashboard,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final loginUiState = ref.watch(loginControllerProvider);
    final isLoading = loginUiState.isLoading || authState is AuthLoading;

    // Listen for auth state changes (success/error)
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next is AuthError && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.message),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      } else if (next is AuthNotEligible && mounted) {
        showAccessDeniedBottomSheet(
          context,
          message: next.message,
          onAcknowledge: () => ref.read(authProvider.notifier).logout(),
        );
      } else if (next is AuthAuthenticated && mounted) {
        unawaited(_handleAuthenticated());
      }
    });

    // Listen for validation errors from controller
    ref.listen<LoginUiState>(loginControllerProvider, (previous, next) {
      if (next.validationError != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.validationError!),
            backgroundColor: AppTheme.warning,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      resizeToAvoidBottomInset: true,
      body: GestureDetector(
        onTap: () => dismissKeyboard(context),
        child: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 44),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // This space allows room for the floating help button
                        const SizedBox(height: 54),

                        // Logo
                        Image.asset(
                          'assets/images/copra_logo_brand.jpeg',
                          width: 120,
                          height: 120,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 20),

                        // Header
                        const Text(
                          'Agent Login',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Login to start profiling growers and premises',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 40),

                        // Username Field
                        CustomTextField(
                          controller: _usernameController,
                          labelText: 'Username',
                          textInputAction: TextInputAction.next,
                          scrollPadding: const EdgeInsets.only(bottom: 88),
                          prefixIcon: Icon(
                            Icons.person_outline,
                            color: Colors.grey.shade600,
                            size: 20,
                          ),
                          validator: validateUsername,
                        ),
                        const SizedBox(height: 16),

                        // Password Field
                        CustomTextField(
                          controller: _passwordController,
                          labelText: 'Password',
                          textInputAction: TextInputAction.done,
                          obscureText: loginUiState.obscurePassword,
                          scrollPadding: const EdgeInsets.only(bottom: 88),
                          prefixIcon: Icon(
                            Icons.lock_outline,
                            color: Colors.grey.shade600,
                            size: 20,
                          ),
                          validator: validatePassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              loginUiState.obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.grey.shade600,
                              size: 20,
                            ),
                            onPressed: () {
                              ref
                                  .read(loginControllerProvider.notifier)
                                  .togglePasswordVisibility();
                            },
                          ),
                          onFieldSubmitted: (_) => _handleLogin(),
                        ),
                        const SizedBox(height: 24),

                        // Login Button
                        SharedButton(
                          onPressed: isLoading ? null : _handleLogin,
                          disabled: isLoading,
                          color: AppTheme.primary,
                          isLoading: isLoading,
                          label: const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailingIcon: isLoading
                              ? null
                              : const Icon(
                                  Icons.arrow_forward,
                                  color: Colors.white,
                                  size: 20,
                                ),
                        ),

                        const SizedBox(height: 40),

                        // Offline notice
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.info.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.info.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: AppTheme.info,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Internet connection is required for login. '
                                  'Once logged in, you can work offline.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),

              // Help button positioned outside the form padding
              Positioned(
                top: 6,
                right: 16,
                child: _LoginHeaderAction(
                  tooltip: 'Help & Support',
                  icon: Icons.support_agent_rounded,
                  onTap: _showHelpSupport,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogin() async {
    // Dismiss keyboard
    FocusScope.of(context).unfocus();

    // Validate form fields before proceeding
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Delegate to controller
    await ref
        .read(loginControllerProvider.notifier)
        .handleLogin(
          username: _usernameController.text,
          password: _passwordController.text,
        );
  }

  void _showHelpSupport() {
    showCustomBottomSheet(context: context, child: const HelpSupportSheet());
  }
}

class _LoginHeaderAction extends StatelessWidget {
  const _LoginHeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 4,
                  spreadRadius: 0,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.black, size: 23),
          ),
        ),
      ),
    );
  }
}

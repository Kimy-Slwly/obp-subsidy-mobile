import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/localization/language_controller.dart';
import '../../core/router/app_routes.dart';
import '../../core/state/app_state.dart';
import '../../widgets/obp_button.dart';
import '../../widgets/obp_card.dart';

/// Non-dismissible screen shown when a driver signs in with a manager-issued
/// temporary password (`users/{uid}.mustChangePassword == true`).
class CreateNewPasswordScreen extends StatefulWidget {
  const CreateNewPasswordScreen({super.key});

  @override
  State<CreateNewPasswordScreen> createState() =>
      _CreateNewPasswordScreenState();
}

class _CreateNewPasswordScreenState extends State<CreateNewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _signOutAndReturnToLogin({String? snackMessage}) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final appState = AppStateScope.of(context);

    try {
      await appState.logout();
    } catch (_) {
      await FirebaseAuth.instance.signOut();
    }

    if (snackMessage != null && snackMessage.isNotEmpty) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(snackMessage),
            backgroundColor: AppColors.statusWarning,
            duration: const Duration(seconds: 4),
          ),
        );
    }

    if (navigator.mounted) {
      navigator.pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
      );
    }
  }

  Future<void> _handleSavePassword() async {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final appState = AppStateScope.of(context);
      final newPassword = _newPasswordController.text;

      await appState.completeForcedPasswordChange(newPassword);

      // Signal Android / Google Password Manager to offer saving the new password
      TextInput.finishAutofillContext(shouldSave: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('pwd_updated_snack')),
          backgroundColor: AppColors.statusSuccess,
        ),
      );
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.shell,
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'requires-recent-login' ||
          e.code == 'user-token-expired') {
        await _signOutAndReturnToLogin(snackMessage: tr('pwd_relogin_err'));
        return;
      }

      final String msg;
      switch (e.code) {
        case 'weak-password':
          msg = tr('pwd_weak_err');
          break;
        case 'network-request-failed':
          msg = tr('login_err_network');
          break;
        default:
          msg = tr(
            'pwd_update_failed',
            params: {'error': e.message ?? e.code},
          );
      }
      setState(() => _errorMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.statusError,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final clean = e.toString().replaceFirst('Exception: ', '');
      final msg = tr('pwd_update_failed', params: {'error': clean});
      setState(() => _errorMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.statusError,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    LanguageScope.of(context);
    final user = AppStateScope.of(context).user;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenMargin,
                vertical: AppDimensions.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420.0),
                child: ObpCard(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48.0,
                            height: 48.0,
                            decoration: BoxDecoration(
                              color: AppColors.brandRedSoft,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusMd,
                              ),
                            ),
                            child: const Icon(
                              Icons.lock_reset_rounded,
                              color: AppColors.brandRed,
                              size: 26.0,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.md),
                          Text(
                            context.tr('create_pwd_title'),
                            style: AppTypography.headlineLg,
                          ),
                          const SizedBox(height: AppDimensions.xs),
                          Text(
                            context.tr('create_pwd_subtitle'),
                            style: AppTypography.bodySm,
                          ),
                          if (user.email.isNotEmpty) ...[
                            const SizedBox(height: AppDimensions.mdCompact),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12.0,
                                vertical: 10.0,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSubtle,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusMd,
                                ),
                                border: Border.all(
                                  color: AppColors.surfaceBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.person_outline_rounded,
                                    size: 16.0,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8.0),
                                  Expanded(
                                    child: Text(
                                      user.email,
                                      style: AppTypography.labelSm.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppDimensions.md),

                          if (_errorMessage != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(
                                AppDimensions.mdCompact,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.statusErrorBg,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusMd,
                                ),
                                border: Border.all(
                                  color: AppColors.statusErrorBorder,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.warning_amber_rounded,
                                    color: AppColors.statusError,
                                    size: 18.0,
                                  ),
                                  const SizedBox(width: 8.0),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: AppTypography.bodySm.copyWith(
                                        color: AppColors.statusErrorText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppDimensions.md),
                          ],

                          Text(
                            context.tr('new_password_label'),
                            style: AppTypography.labelMd,
                          ),
                          const SizedBox(height: AppDimensions.sm),
                          TextFormField(
                            controller: _newPasswordController,
                            obscureText: _obscureNew,
                            autofillHints: const [AutofillHints.newPassword],
                            textInputAction: TextInputAction.next,
                            style: AppTypography.bodyMd.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: context.tr('new_password_hint'),
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                color: AppColors.textMuted,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureNew
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: AppColors.textMuted,
                                ),
                                onPressed: () =>
                                    setState(() => _obscureNew = !_obscureNew),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return context.tr('login_password_required');
                              }
                              if (val.length < 6) {
                                return context.tr('pwd_min_length_err');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDimensions.md),

                          Text(
                            context.tr('confirm_password_label'),
                            style: AppTypography.labelMd,
                          ),
                          const SizedBox(height: AppDimensions.sm),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirm,
                            autofillHints: const [AutofillHints.newPassword],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _handleSavePassword(),
                            style: AppTypography.bodyMd.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: context.tr('confirm_password_hint'),
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                color: AppColors.textMuted,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: AppColors.textMuted,
                                ),
                                onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return context.tr('login_password_required');
                              }
                              if (val != _newPasswordController.text) {
                                return context.tr('pwd_mismatch_err');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDimensions.lg),

                          ObpButton(
                            label: context.tr('save_new_password_cta'),
                            icon: Icons.check_circle_outline_rounded,
                            height: AppDimensions.buttonHeight,
                            isLoading: _isSaving,
                            onPressed: _handleSavePassword,
                          ),
                          const SizedBox(height: AppDimensions.sm),
                          Center(
                            child: TextButton(
                              onPressed: _isSaving
                                  ? null
                                  : () => _signOutAndReturnToLogin(),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.brandRedText,
                                minimumSize: const Size(48.0, 48.0),
                              ),
                              child: Text(
                                context.tr('back_to_sign_in'),
                                style: AppTypography.labelMd.copyWith(
                                  color: AppColors.brandRedText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/localization/language_controller.dart';
import '../../core/router/app_routes.dart';
import '../../core/state/app_state.dart';
import '../../services/auth_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/obp_button.dart';
import '../../widgets/obp_pulse_dot.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isBiometricLoading = false;
  bool _canUseBiometricLogin = false;
  bool _hasFaceBiometric = false;
  bool _hasFingerprintBiometric = false;
  String? _savedBiometricAccount;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkBiometricAvailability();
    });
  }

  Future<void> _checkBiometricAvailability() async {
    if (!mounted) return;
    final bio = AppStateScope.of(context).biometricService;
    final canUse = await bio.canUseSavedBiometricLogin();
    if (!mounted) return;

    if (!canUse) {
      setState(() {
        _canUseBiometricLogin = false;
        _savedBiometricAccount = null;
      });
      return;
    }

    final types = await bio.getAvailableBiometrics();
    final savedLabel = await bio.getSavedAccountLabel();
    if (!mounted) return;

    setState(() {
      _canUseBiometricLogin = true;
      _hasFaceBiometric = types.contains(BiometricType.face);
      _hasFingerprintBiometric = types.contains(BiometricType.fingerprint) ||
          types.contains(BiometricType.strong);
      _savedBiometricAccount = savedLabel;
    });
  }

  Future<void> _handleBiometricLogin() async {
    if (_isLoading || _isBiometricLoading) return;
    setState(() {
      _errorMessage = null;
      _isBiometricLoading = true;
    });

    try {
      final appState = AppStateScope.of(context);
      await appState.loginWithBiometrics(
        localizedReason: tr('bio_prompt_login'),
      );

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        appState.mustChangePassword
            ? AppRoutes.forceChangePassword
            : AppRoutes.shell,
      );
    } on BiometricLoginException catch (e) {
      if (!mounted) return;
      final msg = e.code == 'cancelled'
          ? tr('bio_cancelled_snack')
          : (e.code == 'unavailable'
              ? tr('bio_unavailable_snack')
              : tr('bio_failed_snack'));
      setState(() => _errorMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.statusWarning,
        ),
      );
    } on UnauthorizedRoleException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
      _showRoleDeniedDialog(e.message);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final bool isInvalidCred = e.code == 'invalid-credential' ||
          e.code == 'wrong-password' ||
          e.code == 'user-not-found';
      final msg = isInvalidCred
          ? tr('bio_credentials_expired')
          : _formatFirebaseAuthError(e);
      setState(() => _errorMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.statusError,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final cleanError = e.toString().replaceFirst('Exception: ', '');
      setState(() => _errorMessage = cleanError);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('login_failed_prefix', params: {'error': cleanError}),
          ),
          backgroundColor: AppColors.statusError,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBiometricLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _formatFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'invalid-credential':
      case 'wrong-password':
        return tr('login_err_invalid');
      case 'invalid-email':
        return tr('login_err_email_format');
      case 'user-disabled':
        return tr('login_err_disabled');
      case 'too-many-requests':
        return tr('login_err_too_many');
      case 'network-request-failed':
        return tr('login_err_network');
      default:
        return e.message ?? tr('login_err_generic', params: {'code': e.code});
    }
  }

  Future<void> _handleLogin() async {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final appState = AppStateScope.of(context);
      await appState.login(
        _usernameController.text.trim(),
        _passwordController.text,
      );

      // Trigger Android / Google Password Manager save prompt when appropriate
      TextInput.finishAutofillContext(shouldSave: !appState.mustChangePassword);

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        appState.mustChangePassword
            ? AppRoutes.forceChangePassword
            : AppRoutes.shell,
      );
    } on UnauthorizedRoleException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
      _showRoleDeniedDialog(e.message);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final msg = _formatFirebaseAuthError(e);
      setState(() => _errorMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.statusError,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final cleanError = e.toString().replaceFirst('Exception: ', '');
      setState(() => _errorMessage = cleanError);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('login_failed_prefix', params: {'error': cleanError}),
          ),
          backgroundColor: AppColors.statusError,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showRoleDeniedDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          side: const BorderSide(color: AppColors.statusErrorBorder, width: 1.0),
        ),
        icon: Container(
          width: 52.0,
          height: 52.0,
          decoration: BoxDecoration(
            color: AppColors.statusErrorBg,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.statusErrorBorder, width: 1.0),
          ),
          child: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.statusError,
            size: 28.0,
          ),
        ),
        title: Text(
          ctx.tr('login_role_denied_title'),
          style: AppTypography.headlineMd,
          textAlign: TextAlign.center,
        ),
        content: Text(
          message,
          style: AppTypography.bodyMd,
          textAlign: TextAlign.center,
        ),
        actions: [
          ObpButton(
            label: ctx.tr('understood'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    LanguageScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AmbientGlassBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenMargin,
                vertical: AppDimensions.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildBrandHeader(),
                    const SizedBox(height: AppDimensions.mdCompact),
                    _buildStatusTag(),
                    const SizedBox(height: AppDimensions.lg),
                    _buildLoginCard(),
                    const SizedBox(height: AppDimensions.lg),
                    _buildSupportFootnote(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandHeader() {
    return Column(
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 240.0),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            border: Border.all(
              color: AppColors.surfaceBorder,
              width: 1.0,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            child: Image.asset(
              'assets/images/obp_logo.png',
              height: 52.0,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Image.asset(
                'assets/obp.png',
                height: 52.0,
                fit: BoxFit.contain,
                errorBuilder: (context, error2, stackTrace2) => Container(
                  height: 52.0,
                  alignment: Alignment.center,
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.local_shipping_rounded,
                          color: AppColors.brandRed,
                        ),
                        SizedBox(width: 8.0),
                        Text(
                          'OBP LOGISTICS',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: 0.8,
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
        const SizedBox(height: AppDimensions.md),
        Text(
          context.tr('app_title'),
          style: AppTypography.headlineLg,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppDimensions.xs),
        Text(
          context.tr('login_subtitle'),
          style: AppTypography.bodySm.copyWith(color: AppColors.textOnCanvas),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildStatusTag() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const ObpPulseDot(color: AppColors.statusSuccess, size: 8.0),
        const SizedBox(width: 8.0),
        Flexible(
          child: Text(
            context.tr('login_portal_tag'),
            style: AppTypography.labelSm.copyWith(
              color: AppColors.textOnCanvas,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final controller = TextEditingController(
      text: _usernameController.text.trim(),
    );
    bool isSubmitting = false;
    String? dialogError;

    final bool? sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            side: const BorderSide(color: AppColors.surfaceBorder),
          ),
          title: Text(
            ctx.tr('forgot_pwd_dialog_title'),
            style: AppTypography.headlineMd,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ctx.tr('forgot_pwd_dialog_body'),
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: AppDimensions.md),
              TextField(
                controller: controller,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofocus: true,
                enabled: !isSubmitting,
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: ctx.tr('login_email_hint'),
                  errorText: dialogError,
                  prefixIcon: const Icon(
                    Icons.mail_outline_rounded,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(false),
              child: Text(ctx.tr('cancel')),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandRed,
                foregroundColor: Colors.white,
                minimumSize: const Size(120.0, 48.0),
              ),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final input = controller.text.trim();
                      if (input.isEmpty) {
                        setDialogState(
                          () => dialogError = ctx.tr('login_email_required'),
                        );
                        return;
                      }
                      setDialogState(() {
                        isSubmitting = true;
                        dialogError = null;
                      });
                      try {
                        await AppStateScope.of(context)
                            .submitPasswordResetRequest(input);
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop(true);
                        }
                      } catch (e) {
                        final clean =
                            e.toString().replaceFirst('Exception: ', '');
                        if (ctx.mounted) {
                          setDialogState(() {
                            isSubmitting = false;
                            dialogError = ctx.tr(
                              'forgot_pwd_failed',
                              params: {'error': clean},
                            );
                          });
                        }
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 18.0,
                      height: 18.0,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        color: Colors.white,
                      ),
                    )
                  : Text(ctx.tr('forgot_pwd_submit')),
            ),
          ],
        ),
      ),
    );

    controller.dispose();

    if (sent == true && mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            side: const BorderSide(color: AppColors.surfaceBorder),
          ),
          icon: Container(
            width: 52.0,
            height: 52.0,
            decoration: const BoxDecoration(
              color: AppColors.statusSuccessBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              color: AppColors.statusSuccess,
              size: 28.0,
            ),
          ),
          title: Text(
            ctx.tr('forgot_pwd_sent_title'),
            style: AppTypography.headlineMd,
            textAlign: TextAlign.center,
          ),
          content: Text(
            ctx.tr('forgot_pwd_sent_body'),
            style: AppTypography.bodyMd,
            textAlign: TextAlign.center,
          ),
          actions: [
            ObpButton(
              label: ctx.tr('understood'),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildLoginCard() {
    return GlassCard(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Text(
              context.tr('login_title'),
              style: AppTypography.headlineMd,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4.0),
            Text(
              context.tr('login_desc'),
              style: AppTypography.bodySm,
            ),
            const SizedBox(height: AppDimensions.md),

            if (_errorMessage != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppDimensions.mdCompact),
                decoration: BoxDecoration(
                  color: AppColors.statusErrorBg,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: AppColors.statusErrorBorder,
                    width: 1.0,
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
                          color: AppColors.statusError,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.md),
            ],

            Text(context.tr('login_email_label'), style: AppTypography.labelMd),
            const SizedBox(height: AppDimensions.sm),
            TextFormField(
              controller: _usernameController,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [
                AutofillHints.email,
                AutofillHints.username,
              ],
              textInputAction: TextInputAction.next,
              style: AppTypography.bodyMd.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: context.tr('login_email_hint'),
                prefixIcon: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.textMuted,
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return context.tr('login_email_required');
                }
                return null;
              },
            ),
            const SizedBox(height: AppDimensions.md),

            Text(
              context.tr('login_password_label'),
              style: AppTypography.labelMd,
            ),
            const SizedBox(height: AppDimensions.sm),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleLogin(),
              style: AppTypography.bodyMd.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: context.tr('login_password_hint'),
                prefixIcon: const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.textMuted,
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return context.tr('login_password_required');
                }
                return null;
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: (_isLoading || _isBiometricLoading)
                    ? null
                    : _showForgotPasswordDialog,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brandRedText,
                  minimumSize: const Size(48.0, 48.0),
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                ),
                child: Text(
                  context.tr('forgot_password_btn'),
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.brandRedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.sm),

            ObpButton(
              label: context.tr('login_cta'),
              icon: Icons.login_rounded,
              height: AppDimensions.buttonHeight,
              isLoading: _isLoading,
              onPressed: _isBiometricLoading ? null : _handleLogin,
            ),

            if (_canUseBiometricLogin) ...[
              const SizedBox(height: AppDimensions.md),
              Row(
                children: [
                  const Expanded(
                    child: Divider(height: 1.0, color: AppColors.divider),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    child: Text(
                      context.tr('bio_or_divider'),
                      style: AppTypography.caption,
                    ),
                  ),
                  const Expanded(
                    child: Divider(height: 1.0, color: AppColors.divider),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.md),
              SizedBox(
                width: double.infinity,
                height: AppDimensions.buttonHeight,
                child: OutlinedButton(
                  onPressed: (_isLoading || _isBiometricLoading)
                      ? null
                      : _handleBiometricLogin,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surfaceCard,
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(
                      color: AppColors.outline,
                      width: 1.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusLg),
                    ),
                  ),
                  child: _isBiometricLoading
                      ? const SizedBox(
                          width: 20.0,
                          height: 20.0,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.brandRed,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              (_hasFaceBiometric && !_hasFingerprintBiometric)
                                  ? Icons.face_rounded
                                  : Icons.fingerprint_rounded,
                              size: 22.0,
                              color: AppColors.brandRed,
                            ),
                            const SizedBox(width: 8.0),
                            Flexible(
                              child: Text(
                                (_hasFaceBiometric && !_hasFingerprintBiometric)
                                    ? context.tr('bio_login_btn_face')
                                    : (_hasFingerprintBiometric &&
                                            !_hasFaceBiometric
                                        ? context
                                            .tr('bio_login_btn_fingerprint')
                                        : context.tr('bio_login_btn')),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMd.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              if (_savedBiometricAccount != null &&
                  _savedBiometricAccount!.isNotEmpty) ...[
                const SizedBox(height: 6.0),
                Center(
                  child: Text(
                    context.tr(
                      'bio_saved_as',
                      params: {'account': _savedBiometricAccount!},
                    ),
                    style: AppTypography.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildSupportFootnote() {
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6.0,
          children: [
            const Icon(
              Icons.headset_mic_outlined,
              size: 15.0,
              color: AppColors.textMuted,
            ),
            Text(
              context.tr('login_dispatch_hq'),
              style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
            ),
            Text(
              '+60 7-251 8899',
              style: AppTypography.labelMd.copyWith(
                color: AppColors.brandRedText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6.0),
        Text(
          context.tr('login_compliance_note'),
          style: AppTypography.caption.copyWith(color: AppColors.textHint),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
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
  String? _errorMessage;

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
        return 'Invalid email/Driver ID or password. Please verify your credentials.';
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'user-disabled':
        return 'This driver account has been disabled. Contact Dispatch HQ.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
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

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.shell);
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
          content: Text('Login failed: $cleanError'),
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
        title: const Text(
          'Driver Cabin Access Only',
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
            label: 'Understood',
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.crimsonMid.withValues(alpha: 0.25),
                blurRadius: 24.0,
                offset: const Offset(0, 6),
              ),
            ],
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
                          color: AppColors.crimsonMid,
                        ),
                        SizedBox(width: 8.0),
                        Text(
                          'OBP LOGISTICS',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.crimsonMid,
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
        const Text(
          'OBP Driver Hub',
          style: AppTypography.headlineLg,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppDimensions.xs),
        Text(
          'Targeted Fuel Subsidy & Fleet Access',
          style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildStatusTag() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ObpPulseDot(color: AppColors.statusSuccess, size: 8.0),
          const SizedBox(width: 8.0),
          Flexible(
            child: Text(
              'Firebase Live • Lorry Driver Portal',
              style: AppTypography.labelSm.copyWith(
                color: AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard() {
    return GlassCard(
      accentColor: AppColors.crimsonStart,
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Operator Sign In',
                    style: AppTypography.headlineMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.crimsonMid.withValues(alpha: 0.18),
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusFull),
                    border: Border.all(
                      color: AppColors.crimsonStart.withValues(alpha: 0.45),
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    'SKDS 2.0',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4.0),
            Text(
              'Sign in with your registered email or username (role: lorry_driver)',
              style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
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

            const Text('Email or Username', style: AppTypography.labelMd),
            const SizedBox(height: AppDimensions.sm),
            TextFormField(
              controller: _usernameController,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              style: AppTypography.bodyMd.copyWith(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'driver@obp.com.my',
                prefixIcon: Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.textMuted,
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your email or username';
                }
                return null;
              },
            ),
            const SizedBox(height: AppDimensions.md),

            const Text('Password', style: AppTypography.labelMd),
            const SizedBox(height: AppDimensions.sm),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              style: AppTypography.bodyMd.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Enter password',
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
                  return 'Please enter your password';
                }
                return null;
              },
            ),
            const SizedBox(height: AppDimensions.lg),

            ObpButton(
              label: 'Login to Cabin',
              icon: Icons.login_rounded,
              height: AppDimensions.buttonHeight,
              isLoading: _isLoading,
              onPressed: _handleLogin,
            ),
          ],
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
              'Dispatch HQ:',
              style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
            ),
            Text(
              '+60 7-251 8899',
              style: AppTypography.labelMd.copyWith(
                color: AppColors.crimsonStart,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6.0),
        Text(
          'Protected under SKDS 2.0 Ministry Compliance Engine',
          style: AppTypography.caption.copyWith(color: AppColors.textHint),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

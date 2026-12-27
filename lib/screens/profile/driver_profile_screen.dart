import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/localization/language_controller.dart';
import '../../core/router/app_routes.dart';
import '../../core/state/app_state.dart';
import '../../models/driver_model.dart';
import '../../models/user_model.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/obp_button.dart';
import '../../widgets/obp_card.dart';
import '../../widgets/obp_pulse_dot.dart';
import '../../widgets/obp_status_badge.dart';

class DriverProfileScreen extends StatelessWidget {
  const DriverProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Subscribe to LanguageScope so switching EN <-> BM immediately rebuilds Profile
    final langController = LanguageScope.of(context);
    final appState = AppStateScope.of(context);
    final uid = appState.currentUid;
    final prefs = appState.preferences;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('profile_title')),
      ),
      body: SafeArea(
        bottom: false,
        // Real-time StreamBuilder on `users/{uid}`
        child: StreamBuilder<UserModel?>(
          stream: appState.authService.watchUserProfile(uid),
          initialData: appState.user,
          builder: (context, userSnapshot) {
            final user = userSnapshot.data ?? appState.user;

            // Real-time StreamBuilder on `vehicles/{assignedVehicleID}`
            return StreamBuilder<VehicleModel?>(
              stream: appState.vehicleService.watchAssignedVehicle(
                assignedVehicleID: user.assignedVehicleID,
                driverUid: user.userID,
                driverID: user.driverID,
              ),
              initialData: appState.assignedVehicle.vehicleID.isNotEmpty
                  ? appState.assignedVehicle
                  : null,
              builder: (context, vehicleSnapshot) {
                final vehicle =
                    vehicleSnapshot.data ?? appState.assignedVehicle;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.screenMargin,
                    AppDimensions.sm,
                    AppDimensions.screenMargin,
                    AppDimensions.bottomScrollClearance,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Driver Identity Card
                      _buildIdentityCard(context, user, vehicle),
                      const SizedBox(height: AppDimensions.mdCompact),

                      // Live Vehicle & Quota Metrics 3-Tile Row
                      _buildMetricsRow(context, vehicle),
                      const SizedBox(height: AppDimensions.lg),

                      // Section 1: Live Driver Account Details
                      _buildSectionHeader(context.tr('section_driver_details')),
                      const SizedBox(height: AppDimensions.sm),
                      _buildDriverDetailsCard(context, user),
                      const SizedBox(height: AppDimensions.lg),

                      // Section 2: Assigned Lorry Specifics
                      _buildSectionHeader(
                        context.tr('section_vehicle_details'),
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      _buildVehicleDetailsCard(context, vehicle),
                      const SizedBox(height: AppDimensions.lg),

                      // Section 3: App Preferences & Operational Support
                      _buildSectionHeader(context.tr('section_preferences')),
                      const SizedBox(height: AppDimensions.sm),
                      _buildPreferencesCard(
                        context,
                        prefs,
                        appState,
                        langController,
                      ),
                      const SizedBox(height: AppDimensions.lg),

                      // Working Log Out Button
                      ObpButton(
                        label: context.tr('log_out_hub'),
                        icon: Icons.logout_rounded,
                        variant: ObpButtonVariant.outline,
                        onPressed: () =>
                            _showLogoutConfirmDialog(context, appState),
                      ),
                      const SizedBox(height: AppDimensions.md),

                      Center(
                        child: Column(
                          children: [
                            Text(
                              context.tr('footer_live_prod'),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textHint,
                              ),
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              context.tr('footer_company'),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textHint,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: AppTypography.labelMd.copyWith(
        color: AppColors.textSecondary,
      ),
    );
  }

  Widget _buildIdentityCard(
    BuildContext context,
    UserModel user,
    VehicleModel vehicle,
  ) {
    return ObpCard(
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 60.0,
                height: 60.0,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.surfaceBorder,
                    width: 1.0,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  user.initials,
                  style: AppTypography.headlineLg.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Positioned(
                bottom: 2,
                right: 2,
                child: ObpPulseDot(color: AppColors.statusSuccess, size: 12.0),
              ),
            ],
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName.isNotEmpty
                      ? user.displayName
                      : context.tr('lorry_driver_fallback'),
                  style: AppTypography.headlineMd,
                ),
                const SizedBox(height: 2.0),
                Text(
                  '${user.driverID.isNotEmpty ? user.driverID : user.userID} · ${user.role}',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8.0),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 4.0,
                  children: [
                    if (vehicle.plateNumber.isNotEmpty)
                      ObpStatusBadge.neutral(
                        label: vehicle.plateNumber,
                        icon: Icons.local_shipping_outlined,
                      ),
                    ObpStatusBadge.verified(
                      label: context.tr('active_shift'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsRow(BuildContext context, VehicleModel vehicle) {
    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            context.tr('metric_quota_left'),
            '${vehicle.remainingQuota.toStringAsFixed(0)} L',
            Icons.local_gas_station_outlined,
            AppColors.statusSuccess,
          ),
        ),
        const SizedBox(width: 8.0),
        Expanded(
          child: _buildMetricTile(
            context.tr('metric_used'),
            '${vehicle.currentQuotaUsage.toStringAsFixed(0)} L',
            Icons.water_drop_outlined,
            AppColors.brandRed,
          ),
        ),
        const SizedBox(width: 8.0),
        Expanded(
          child: _buildMetricTile(
            context.tr('metric_odometer'),
            '${vehicle.lastOdometer} km',
            Icons.speed_rounded,
            AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return ObpCard(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
      child: Column(
        children: [
          Icon(icon, size: 20.0, color: color),
          const SizedBox(height: 6.0),
          Text(
            value,
            style: AppTypography.labelLg.copyWith(
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2.0),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDriverDetailsCard(BuildContext context, UserModel user) {
    return ObpCard(
      child: Column(
        children: [
          _buildInfoRow(
            context.tr('field_driver_id'),
            user.driverID.isNotEmpty ? user.driverID : user.userID,
            isHighlight: true,
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_full_name'),
            user.name.isNotEmpty ? user.name : user.displayName,
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_username'),
            user.username.isNotEmpty ? user.username : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_email'),
            user.email.isNotEmpty ? user.email : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_contact'),
            user.contactNum.isNotEmpty ? user.contactNum : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_gdl_license'),
            user.licenseNo.isNotEmpty ? user.licenseNo : '-',
            isHighlight: true,
          ),
          const Divider(height: 18.0),
          _buildInfoRow(context.tr('field_access_role'), user.role),
        ],
      ),
    );
  }

  Widget _buildVehicleDetailsCard(BuildContext context, VehicleModel vehicle) {
    final hasVehicle =
        vehicle.vehicleID.isNotEmpty || vehicle.plateNumber.isNotEmpty;

    return ObpCard(
      child: Column(
        children: [
          _buildInfoRow(
            context.tr('field_plate_number'),
            hasVehicle ? vehicle.plateNumber : context.tr('unassigned'),
            isHighlight: true,
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_vehicle_id'),
            vehicle.vehicleID.isNotEmpty ? vehicle.vehicleID : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_lorry_model'),
            vehicle.model.isNotEmpty ? vehicle.model : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_quota_limit'),
            context.tr(
              'litres_per_month',
              params: {'litres': vehicle.skdsQuotaLimit.toStringAsFixed(0)},
            ),
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_quota_usage'),
            context.tr(
              'litres_value',
              params: {'litres': vehicle.currentQuotaUsage.toStringAsFixed(1)},
            ),
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_last_odo'),
            '${vehicle.lastOdometer} km',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_manager_id'),
            vehicle.managerID.isNotEmpty ? vehicle.managerID : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            context.tr('field_op_status'),
            vehicle.status.toLowerCase() == 'active'
                ? context.tr('active')
                : vehicle.status,
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesCard(
    BuildContext context,
    DriverPreferences prefs,
    AppState appState,
    LanguageController langController,
  ) {
    return ObpCard(
      child: Column(
        children: [
          SwitchListTile(
            title: Text(
              context.tr('pref_biometric_title'),
              style: AppTypography.bodyMd,
            ),
            subtitle: Text(
              context.tr('pref_biometric_sub'),
              style: AppTypography.caption,
            ),
            value: prefs.biometricEnabled,
            activeTrackColor: AppColors.brandRed,
            activeThumbColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            onChanged: (val) => _handleBiometricToggle(context, appState, val),
          ),
          const Divider(height: 14.0),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('pref_language_title'),
                        style: AppTypography.bodyMd,
                      ),
                      Text(
                        context.tr('pref_language_sub'),
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12.0),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    (label: 'EN', code: LanguageController.english),
                    (label: 'BM', code: LanguageController.malay),
                  ].map((option) {
                    final isSel = langController.languageCode == option.code;
                    return Padding(
                      padding: const EdgeInsets.only(left: 6.0),
                      child: ChoiceChip(
                        label: Text(option.label),
                        selected: isSel,
                        selectedColor: AppColors.brandRed,
                        backgroundColor: AppColors.surfaceSubtle,
                        side: BorderSide(
                          color: isSel
                              ? AppColors.brandRed
                              : AppColors.surfaceBorder,
                        ),
                        labelStyle: AppTypography.labelSm.copyWith(
                          color: isSel
                              ? AppColors.onBrandRed
                              : AppColors.textPrimary,
                        ),
                        onSelected: (_) async {
                          await appState.setLanguage(option.code);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(tr('language_switched_snack')),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                          }
                        },
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const Divider(height: 14.0),

          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.phone_in_talk_rounded,
              color: AppColors.brandRed,
            ),
            title: Text(
              context.tr('pref_hotline_title'),
              style: AppTypography.bodyMd,
            ),
            subtitle: Text(
              context.tr('pref_hotline_sub'),
              style: AppTypography.caption,
            ),
            trailing: const Icon(
              Icons.copy_rounded,
              size: 18.0,
              color: AppColors.textMuted,
            ),
            onTap: () async {
              await Clipboard.setData(
                const ClipboardData(text: '+60 7-251 8899'),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(context.tr('hotline_copied_snack')),
                    ),
                  );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    String? subValue,
    bool isHighlight = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.textSecondary,
            ),
            softWrap: true,
          ),
        ),
        const SizedBox(width: 12.0),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                textAlign: TextAlign.end,
                softWrap: true,
                style: AppTypography.labelMd.copyWith(
                  color: isHighlight
                      ? AppColors.brandRedText
                      : AppColors.textPrimary,
                ),
              ),
              if (subValue != null && subValue.isNotEmpty) ...[
                const SizedBox(height: 2.0),
                Text(
                  subValue,
                  textAlign: TextAlign.end,
                  softWrap: true,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textHint,
                    fontSize: 11.0,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handleBiometricToggle(
    BuildContext context,
    AppState appState,
    bool enable,
  ) async {
    if (!enable) {
      await appState.disableBiometricLogin();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.tr('bio_disabled_snack'))),
        );
      return;
    }

    final available = await appState.biometricService.isBiometricAvailable();
    if (!context.mounted) return;
    if (!available) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.tr('bio_unavailable_snack')),
            backgroundColor: AppColors.statusWarning,
          ),
        );
      return;
    }

    String? confirmedPassword;
    if (!appState.hasInMemorySessionPassword) {
      confirmedPassword = await _showConfirmPasswordDialog(context);
      if (confirmedPassword == null || confirmedPassword.isEmpty) return;
      if (!context.mounted) return;
    }

    try {
      final result = await appState.enableBiometricLogin(
        localizedReason: context.tr('bio_prompt_enable'),
        passwordOverride: confirmedPassword,
      );
      if (!context.mounted) return;

      if (result.success) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(context.tr('bio_enabled_snack')),
              backgroundColor: AppColors.statusSuccess,
            ),
          );
      } else {
        final isCancelled = result.errorCode == 'userCanceled' ||
            result.errorCode == 'systemCanceled';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                isCancelled
                    ? context.tr('bio_cancelled_snack')
                    : context.tr('bio_failed_snack'),
              ),
              backgroundColor: AppColors.statusWarning,
            ),
          );
      }
    } on FirebaseAuthException catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.tr('login_err_invalid')),
            backgroundColor: AppColors.statusError,
          ),
        );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.tr('bio_failed_snack')),
            backgroundColor: AppColors.statusError,
          ),
        );
    }
  }

  Future<String?> _showConfirmPasswordDialog(BuildContext context) async {
    final controller = TextEditingController();
    bool obscure = true;
    String? errorText;

    final String? result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            side: const BorderSide(color: AppColors.surfaceBorder),
          ),
          title: Text(
            ctx.tr('bio_confirm_pwd_title'),
            style: AppTypography.headlineMd,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ctx.tr('bio_confirm_pwd_body'),
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: AppDimensions.md),
              TextField(
                controller: controller,
                obscureText: obscure,
                autofocus: true,
                style: AppTypography.bodyMd,
                decoration: InputDecoration(
                  hintText: ctx.tr('login_password_hint'),
                  errorText: errorText,
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.textMuted,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () => setDialogState(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: Text(ctx.tr('cancel')),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandRed,
                foregroundColor: Colors.white,
                minimumSize: const Size(120.0, 48.0),
              ),
              onPressed: () {
                if (controller.text.isEmpty) {
                  setDialogState(
                    () => errorText = ctx.tr('login_password_required'),
                  );
                  return;
                }
                Navigator.of(ctx).pop(controller.text);
              },
              child: Text(ctx.tr('bio_confirm_pwd_cta')),
            ),
          ],
        ),
      ),
    );

    controller.dispose();
    return result;
  }

  void _showLogoutConfirmDialog(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          side: const BorderSide(color: AppColors.surfaceBorder),
        ),
        title: Text(
          ctx.tr('logout_dialog_title'),
          style: AppTypography.headlineMd,
        ),
        content: Text(
          ctx.tr('logout_dialog_body'),
          style: AppTypography.bodyMd,
        ),
        actions: [
          TextButton(
            child: Text(ctx.tr('cancel')),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusError,
              foregroundColor: Colors.white,
              minimumSize: const Size(110.0, 48.0),
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await appState.logout();
              if (context.mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.login,
                  (route) => false,
                );
              }
            },
            child: Text(ctx.tr('logout_confirm')),
          ),
        ],
      ),
    );
  }
}

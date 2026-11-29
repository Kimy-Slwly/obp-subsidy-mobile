import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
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
    final appState = AppStateScope.of(context);
    final uid = appState.currentUid;
    final prefs = appState.preferences;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Driver Profile'),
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
                      // Driver Identity Spotlight Bento Card
                      _buildIdentityCard(user, vehicle),
                      const SizedBox(height: AppDimensions.mdCompact),

                      // Live Vehicle & Quota Metrics 3-Tile Bento Row
                      _buildMetricsRow(vehicle, appState),
                      const SizedBox(height: AppDimensions.lg),

                      // Section 1: Live Driver Account Details (`users` collection)
                      _buildSectionHeader('Driver Account Details (Firestore)'),
                      const SizedBox(height: AppDimensions.sm),
                      _buildDriverDetailsCard(user),
                      const SizedBox(height: AppDimensions.lg),

                      // Section 2: Assigned Lorry Specifics (`vehicles` collection)
                      _buildSectionHeader('Assigned Lorry Details (Firestore)'),
                      const SizedBox(height: AppDimensions.sm),
                      _buildVehicleDetailsCard(vehicle),
                      const SizedBox(height: AppDimensions.lg),

                      // Section 3: App Preferences & Operational Support
                      _buildSectionHeader('App Preferences & Support'),
                      const SizedBox(height: AppDimensions.sm),
                      _buildPreferencesCard(context, prefs, appState),
                      const SizedBox(height: AppDimensions.lg),

                      // Working Log Out Button
                      ObpButton(
                        label: 'Log Out of Driver Hub',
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
                              'OBP Driver Hub • Firebase Live Production',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textHint,
                              ),
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              'Ong Brothers Petroleum Sdn. Bhd.',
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

  Widget _buildIdentityCard(UserModel user, VehicleModel vehicle) {
    return ObpCard(
      accentColor: AppColors.crimsonStart,
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 64.0,
                height: 64.0,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.surfaceBorder,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  user.initials,
                  style: AppTypography.headlineLg.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
              const Positioned(
                bottom: 0,
                right: 0,
                child: ObpPulseDot(color: AppColors.statusSuccess, size: 14.0),
              ),
            ],
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName.isNotEmpty ? user.displayName : 'Lorry Driver',
                  style: AppTypography.headlineMd,
                ),
                const SizedBox(height: 2.0),
                Text(
                  '${user.driverID.isNotEmpty ? user.driverID : user.userID} • ${user.role}',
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
                    ObpStatusBadge.verified(label: 'Active Shift'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsRow(VehicleModel vehicle, AppState appState) {
    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            'Quota Left',
            '${vehicle.remainingQuota.toStringAsFixed(0)} L',
            Icons.local_gas_station_outlined,
            AppColors.statusSuccess,
          ),
        ),
        const SizedBox(width: 8.0),
        Expanded(
          child: _buildMetricTile(
            'Used',
            '${vehicle.currentQuotaUsage.toStringAsFixed(0)} L',
            Icons.water_drop_outlined,
            AppColors.crimsonStart,
          ),
        ),
        const SizedBox(width: 8.0),
        Expanded(
          child: _buildMetricTile(
            'Odometer',
            '${vehicle.lastOdometer} KM',
            Icons.speed_rounded,
            Colors.white,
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

  Widget _buildDriverDetailsCard(UserModel user) {
    return ObpCard(
      child: Column(
        children: [
          _buildInfoRow(
            'Driver ID',
            user.driverID.isNotEmpty ? user.driverID : user.userID,
            isHighlight: true,
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'Full Name',
            user.name.isNotEmpty ? user.name : user.displayName,
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'Username',
            user.username.isNotEmpty ? user.username : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'Email Address',
            user.email.isNotEmpty ? user.email : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'Contact Number',
            user.contactNum.isNotEmpty ? user.contactNum : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'GDL License No',
            user.licenseNo.isNotEmpty ? user.licenseNo : '-',
            isHighlight: true,
          ),
          const Divider(height: 18.0),
          _buildInfoRow('Access Role', user.role),
        ],
      ),
    );
  }

  Widget _buildVehicleDetailsCard(VehicleModel vehicle) {
    final hasVehicle =
        vehicle.vehicleID.isNotEmpty || vehicle.plateNumber.isNotEmpty;

    return ObpCard(
      child: Column(
        children: [
          _buildInfoRow(
            'Plate Number',
            hasVehicle ? vehicle.plateNumber : 'Unassigned',
            isHighlight: true,
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'Vehicle ID',
            vehicle.vehicleID.isNotEmpty ? vehicle.vehicleID : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'Lorry Model',
            vehicle.model.isNotEmpty ? vehicle.model : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'SKDS Quota Limit',
            '${vehicle.skdsQuotaLimit.toStringAsFixed(0)} Litres / Month',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'Current Quota Usage',
            '${vehicle.currentQuotaUsage.toStringAsFixed(1)} Litres',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'Last Approved Odometer',
            '${vehicle.lastOdometer} KM',
          ),
          const Divider(height: 18.0),
          _buildInfoRow(
            'Manager ID',
            vehicle.managerID.isNotEmpty ? vehicle.managerID : '-',
          ),
          const Divider(height: 18.0),
          _buildInfoRow('Operational Status', vehicle.status),
        ],
      ),
    );
  }

  Widget _buildPreferencesCard(
    BuildContext context,
    DriverPreferences prefs,
    AppState appState,
  ) {
    return ObpCard(
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Biometric Login', style: AppTypography.bodyMd),
            subtitle: const Text(
              'Quick login via FaceID or Fingerprint',
              style: AppTypography.caption,
            ),
            value: prefs.biometricEnabled,
            activeTrackColor: AppColors.crimsonMid,
            activeThumbColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            onChanged: (val) => appState.toggleBiometrics(val),
          ),
          const Divider(height: 14.0),

          SwitchListTile(
            title:
                const Text('Auto-Flash for OCR', style: AppTypography.bodyMd),
            subtitle: const Text(
              'Enhance odometer detection in night cabins',
              style: AppTypography.caption,
            ),
            value: prefs.autoFlashEnabled,
            activeTrackColor: AppColors.crimsonMid,
            activeThumbColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            onChanged: (val) => appState.toggleAutoFlash(val),
          ),
          const Divider(height: 14.0),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('App Language', style: AppTypography.bodyMd),
                      Text(
                        'Choose interface language',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12.0),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: ['EN', 'BM'].map((lang) {
                    final isSel = prefs.language == lang;
                    return Padding(
                      padding: const EdgeInsets.only(left: 6.0),
                      child: ChoiceChip(
                        label: Text(lang),
                        selected: isSel,
                        selectedColor: AppColors.crimsonMid,
                        backgroundColor: Colors.white.withValues(alpha: 0.06),
                        side: BorderSide(
                          color: isSel
                              ? AppColors.crimsonStart
                              : AppColors.surfaceBorder,
                        ),
                        labelStyle: AppTypography.labelSm.copyWith(
                          color: isSel ? Colors.white : AppColors.textSecondary,
                        ),
                        onSelected: (_) => appState.setLanguage(lang),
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
              color: AppColors.crimsonStart,
            ),
            title: const Text(
              'Emergency Dispatch Hotline',
              style: AppTypography.bodyMd,
            ),
            subtitle: const Text(
              '+60 7-251 8899 (24/7 Operations)',
              style: AppTypography.caption,
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14.0,
              color: AppColors.textMuted,
            ),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Dialing Dispatch HQ: +60 7-251 8899'),
                ),
              );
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
                      ? AppColors.crimsonStart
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

  void _showLogoutConfirmDialog(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          side: const BorderSide(color: AppColors.surfaceBorder),
        ),
        title: const Text(
          'Log Out of Cabin?',
          style: AppTypography.headlineMd,
        ),
        content: const Text(
          'You will be signed out of Firebase Authentication and returned to the operator sign-in screen.',
          style: AppTypography.bodyMd,
        ),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimsonMid,
              foregroundColor: Colors.white,
              minimumSize: const Size(110.0, 44.0),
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
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }
}

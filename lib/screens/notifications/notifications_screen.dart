import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/state/app_state.dart';
import '../../models/notification_model.dart';
import '../../models/quota_model.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/obp_card.dart';
import '../../widgets/obp_status_badge.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final user = appState.user;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Notifications'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.done_all_rounded, size: 17.0),
            label: const Text('Mark all as read'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.crimsonStart,
            ),
            onPressed: () async {
              await appState.markAllNotificationsRead();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'All notifications marked as read in Firestore.',
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: AmbientGlassBackground(
        child: SafeArea(
          bottom: false,
          // Real-time StreamBuilder on `notifications` where `userID == uid` (newest first)
          child: StreamBuilder<List<NotificationModel>>(
            stream: appState.notificationService.watchUserNotifications(
              uid: user.userID,
              driverID: user.driverID,
            ),
            builder: (context, notifSnapshot) {
              final allNotifications =
                  notifSnapshot.data ?? const <NotificationModel>[];

              return SingleChildScrollView(
                padding: const EdgeInsets.only(
                  top: AppDimensions.sm,
                  bottom: AppDimensions.bottomScrollClearance,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Live SKDS Quota Pulse Hero Card
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.screenMargin,
                      ),
                      child: StreamBuilder<VehicleModel?>(
                        stream: appState.vehicleService.watchAssignedVehicle(
                          assignedVehicleID: user.assignedVehicleID,
                          driverUid: user.userID,
                          driverID: user.driverID,
                        ),
                        initialData:
                            appState.assignedVehicle.vehicleID.isNotEmpty
                                ? appState.assignedVehicle
                                : null,
                        builder: (context, vehSnap) {
                          final vehicle =
                              vehSnap.data ?? appState.assignedVehicle;
                          return _buildPulseHeroCard(vehicle);
                        },
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Notifications List or Clean Empty State
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.screenMargin,
                      ),
                      child: notifSnapshot.connectionState ==
                                  ConnectionState.waiting &&
                              !notifSnapshot.hasData
                          ? const ObpCard(
                              child: Center(
                                child: Padding(
                                  padding: EdgeInsets.all(20.0),
                                  child: CircularProgressIndicator(
                                    color: AppColors.crimsonStart,
                                  ),
                                ),
                              ),
                            )
                          : allNotifications.isNotEmpty
                              ? ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: allNotifications.length,
                                  separatorBuilder: (ctx, i) => const SizedBox(
                                    height: AppDimensions.mdCompact,
                                  ),
                                  itemBuilder: (ctx, i) {
                                    final item = allNotifications[i];
                                    return _buildNotificationCard(
                                      item,
                                      appState,
                                    );
                                  },
                                )
                              : _buildEmptyState(),
                    ),

                    const SizedBox(height: AppDimensions.lg),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.screenMargin,
                      ),
                      child: Center(
                        child: Text(
                          'End of Alerts Feed • Synchronized with Cloud Firestore',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textHint,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPulseHeroCard(VehicleModel vehicle) {
    final percentUsed = vehicle.usagePercentage;
    final remaining = vehicle.remainingQuota;
    final resetDate = QuotaModel.formatNextResetDate();

    return ObpCard(
      accentColor: AppColors.crimsonStart,
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${(percentUsed * 100).toStringAsFixed(0)}% Monthly Allowance Consumed',
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              percentUsed >= 0.75
                  ? ObpStatusBadge.warning(label: 'HIGH USAGE')
                  : ObpStatusBadge.verified(label: 'ACTIVE'),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            child: SizedBox(
              height: 8.0,
              child: LinearProgressIndicator(
                value: percentUsed,
                backgroundColor: Colors.black.withValues(alpha: 0.35),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.crimsonStart,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            'Remaining quota: ${remaining.toStringAsFixed(1)} L / ${vehicle.skdsQuotaLimit.toStringAsFixed(0)} L before reset on $resetDate.',
            style: AppTypography.bodySm.copyWith(fontSize: 12.0),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(NotificationModel item, AppState appState) {
    IconData icon;
    Color iconColor;
    Color iconBg;
    Color iconBorder;
    Widget statusPill;

    switch (item.priority) {
      case NotificationPriority.high:
        icon = Icons.warning_amber_rounded;
        iconColor = AppColors.statusError;
        iconBg = AppColors.statusErrorBg;
        iconBorder = AppColors.statusErrorBorder;
        statusPill = ObpStatusBadge.anomaly(label: 'Alert');
        break;
      case NotificationPriority.normal:
        if (item.category == NotificationCategory.maintenance) {
          icon = Icons.build_circle_rounded;
          iconColor = AppColors.statusWarning;
          iconBg = AppColors.statusWarningBg;
          iconBorder = AppColors.statusWarningBorder;
          statusPill = ObpStatusBadge.warning(label: 'Pending');
        } else {
          icon = Icons.check_circle_rounded;
          iconColor = AppColors.statusSuccess;
          iconBg = AppColors.statusSuccessBg;
          iconBorder = AppColors.statusSuccessBorder;
          statusPill = ObpStatusBadge.verified(label: 'Logged');
        }
        break;
      case NotificationPriority.low:
        icon = Icons.info_outline_rounded;
        iconColor = AppColors.crimsonStart;
        iconBg = Colors.white.withValues(alpha: 0.08);
        iconBorder = AppColors.surfaceBorder;
        statusPill = ObpStatusBadge.neutral(label: 'Info');
        break;
    }

    return ObpCard(
      border: Border.all(
        color: item.isRead
            ? AppColors.surfaceBorder
            : AppColors.crimsonStart.withValues(alpha: 0.5),
        width: 1.0,
      ),
      onTap: () {
        if (!item.isRead) {
          appState.markNotificationRead(item.notificationID);
        }
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40.0,
            height: 40.0,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: iconBorder, width: 1.0),
            ),
            child: Icon(icon, color: iconColor, size: 20.0),
          ),
          const SizedBox(width: AppDimensions.mdCompact),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight:
                              item.isRead ? FontWeight.w600 : FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    statusPill,
                  ],
                ),
                const SizedBox(height: 6.0),
                Text(
                  item.message,
                  style: AppTypography.bodySm,
                ),
                const SizedBox(height: 10.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!item.isRead)
                          Container(
                            width: 7.0,
                            height: 7.0,
                            margin: const EdgeInsets.only(right: 6.0),
                            decoration: const BoxDecoration(
                              color: AppColors.crimsonStart,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Text(
                          item.timeAgo,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      item.isRead ? 'Read' : 'Tap to mark read',
                      style: AppTypography.caption.copyWith(
                        color: item.isRead
                            ? AppColors.textHint
                            : AppColors.crimsonStart,
                        fontWeight:
                            item.isRead ? FontWeight.w500 : FontWeight.w700,
                      ),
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

  Widget _buildEmptyState() {
    return ObpCard(
      padding: const EdgeInsets.all(AppDimensions.xl),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.notifications_off_outlined,
              size: 44.0,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppDimensions.md),
            const Text('No Notifications', style: AppTypography.headlineMd),
            const SizedBox(height: 4.0),
            Text(
              'You have no notifications in Cloud Firestore yet.',
              style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

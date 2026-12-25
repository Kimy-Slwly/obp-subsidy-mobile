import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/localization/language_controller.dart';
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
    // Subscribe to LanguageScope for instant EN/BM switching
    LanguageScope.of(context);
    final appState = AppStateScope.of(context);
    final user = appState.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('alerts_title')),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.done_all_rounded, size: 17.0),
            label: Text(context.tr('mark_all_read')),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.brandRedText,
            ),
            onPressed: () async {
              await appState.markAllNotificationsRead();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.tr('all_marked_read_snack')),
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
                          return _buildPulseHeroCard(context, vehicle);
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
                                    color: AppColors.brandRed,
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
                                      ctx,
                                      item,
                                      appState,
                                    );
                                  },
                                )
                              : _buildEmptyState(context),
                    ),

                    const SizedBox(height: AppDimensions.lg),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.screenMargin,
                      ),
                      child: Center(
                        child: Text(
                          context.tr('alerts_end_footer'),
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

  Widget _buildPulseHeroCard(BuildContext context, VehicleModel vehicle) {
    final percentUsed = vehicle.usagePercentage;
    final remaining = vehicle.remainingQuota;
    final resetDate = QuotaModel.formatNextResetDate();

    return ObpCard(
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'monthly_allowance_used',
                    params: {'pct': (percentUsed * 100).toStringAsFixed(0)},
                  ),
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              Text(
                percentUsed >= 0.75
                    ? context.tr('high_usage')
                    : context.tr('active'),
                style: AppTypography.labelSm.copyWith(
                  color: percentUsed >= 0.75
                      ? AppColors.statusWarningText
                      : AppColors.statusSuccessText,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4.0),
            child: SizedBox(
              height: 8.0,
              child: LinearProgressIndicator(
                value: percentUsed,
                backgroundColor: AppColors.surfaceBorder,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.brandRed,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            context.tr(
              'remaining_before_reset',
              params: {
                'rem': remaining.toStringAsFixed(1),
                'limit': vehicle.skdsQuotaLimit.toStringAsFixed(0),
                'date': resetDate,
              },
            ),
            style: AppTypography.bodySm.copyWith(fontSize: 12.0),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    NotificationModel item,
    AppState appState,
  ) {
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
        statusPill = ObpStatusBadge.anomaly(label: context.tr('status_alert'));
        break;
      case NotificationPriority.normal:
        if (item.category == NotificationCategory.maintenance) {
          icon = Icons.build_circle_rounded;
          iconColor = AppColors.statusWarning;
          iconBg = AppColors.statusWarningBg;
          iconBorder = AppColors.statusWarningBorder;
          statusPill =
              ObpStatusBadge.warning(label: context.tr('status_pending'));
        } else {
          icon = Icons.check_circle_rounded;
          iconColor = AppColors.statusSuccess;
          iconBg = AppColors.statusSuccessBg;
          iconBorder = AppColors.statusSuccessBorder;
          statusPill =
              ObpStatusBadge.verified(label: context.tr('status_logged'));
        }
        break;
      case NotificationPriority.low:
        icon = Icons.info_outline_rounded;
        iconColor = AppColors.brandRed;
        iconBg = AppColors.brandRedSoft;
        iconBorder = AppColors.brandRedBorder;
        statusPill = ObpStatusBadge.neutral(label: context.tr('status_info'));
        break;
    }

    return ObpCard(
      border: Border.all(
        color: item.isRead ? AppColors.surfaceBorder : AppColors.brandRed,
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
                              color: AppColors.brandRed,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Text(
                          item.timeAgo,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      item.isRead
                          ? context.tr('read_label')
                          : context.tr('tap_mark_read'),
                      style: AppTypography.caption.copyWith(
                        color: item.isRead
                            ? AppColors.textSecondary
                            : AppColors.brandRedText,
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

  Widget _buildEmptyState(BuildContext context) {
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
            Text(
              context.tr('no_notifications_title'),
              style: AppTypography.headlineMd,
            ),
            const SizedBox(height: 4.0),
            Text(
              context.tr('no_notifications_desc'),
              style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/router/app_routes.dart';
import '../../core/state/app_state.dart';
import '../../models/notification_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/obp_card.dart';
import '../../widgets/obp_status_badge.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationCategory _selectedCategory = NotificationCategory.all;

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final quota = appState.quota;
    final allNotifications = appState.notifications;

    final filtered = _selectedCategory == NotificationCategory.all
        ? allNotifications
        : allNotifications
            .where((n) => n.category == _selectedCategory)
            .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Notifications'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.done_all_rounded, size: 17.0),
            label: const Text('Mark all read'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.crimsonStart,
            ),
            onPressed: () {
              appState.markAllNotificationsRead();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'All notifications marked as read in Firestore.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: AmbientGlassBackground(
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(
              top: AppDimensions.sm,
              bottom: AppDimensions.bottomScrollClearance,
            ),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Driver Fleet Pulse Quick Glance Hero Bento Card
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenMargin,
                ),
                child: _buildPulseHeroCard(quota),
              ),
              const SizedBox(height: AppDimensions.mdCompact),

              // Filter Category Chips (Edge-to-Edge horizontal scrolling)
              _buildFilterChips(allNotifications),
              const SizedBox(height: AppDimensions.md),

              // Notifications List or Clean Empty State
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenMargin,
                ),
                child: filtered.isNotEmpty
                    ? ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filtered.length,
                        separatorBuilder: (ctx, i) =>
                            const SizedBox(height: AppDimensions.mdCompact),
                        itemBuilder: (ctx, i) {
                          final item = filtered[i];
                          return _buildNotificationCard(item, appState);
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
              const SizedBox(height: AppDimensions.xl),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildPulseHeroCard(dynamic quota) {
    final percentUsed = (quota.percentageUsed / 100.0).clamp(0.0, 1.0);

    return ObpCard(
      accentColor: AppColors.primaryContainer,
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
              ObpStatusBadge.warning(label: 'NOTICE'),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            child: SizedBox(
              height: 8.0,
              child: LinearProgressIndicator(
                value: percentUsed,
                backgroundColor: AppColors.surfaceContainerLowest,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primaryContainer,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            'Remaining quota: ${quota.currentBalance.toStringAsFixed(0)} L before reset on ${quota.resetDate}.',
            style: AppTypography.bodySm.copyWith(fontSize: 12.0),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(List<NotificationModel> all) {
    return SizedBox(
      height: 40.0,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.stylus,
            PointerDeviceKind.trackpad,
          },
        ),
        child: ListView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          primary: false,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.screenMargin,
          ),
          clipBehavior: Clip.none,
          children: NotificationCategory.values.map((cat) {
            final isSelected = cat == _selectedCategory;
            final count = cat == NotificationCategory.all
                ? all.length
                : all.where((n) => n.category == cat).length;

            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Builder(
                builder: (chipContext) {
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusFull),
                      gradient: isSelected
                          ? AppColors.crimsonGradient
                          : LinearGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.08),
                                Colors.white.withValues(alpha: 0.04),
                              ],
                            ),
                      border: Border.all(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.32)
                            : AppColors.surfaceBorder,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.crimsonMid
                                    .withValues(alpha: 0.35),
                                blurRadius: 12.0,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusFull),
                      child: InkWell(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusFull),
                        onTap: () {
                          setState(() => _selectedCategory = cat);
                          Scrollable.ensureVisible(
                            chipContext,
                            duration: const Duration(milliseconds: 250),
                            alignment: 0.5,
                            curve: Curves.easeInOut,
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14.0),
                          child: Center(
                            child: Text(
                              '${cat.label} ($count)',
                              style: AppTypography.labelSm.copyWith(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          }).toList(),
        ),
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
        icon = Icons.gpp_bad_rounded;
        iconColor = AppColors.statusError;
        iconBg = AppColors.statusErrorBg;
        iconBorder = AppColors.statusErrorBorder;
        statusPill = ObpStatusBadge.anomaly(label: 'Anomaly Flagged');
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
          statusPill = ObpStatusBadge.verified(label: 'Approved');
        }
        break;
      case NotificationPriority.low:
        icon = Icons.info_outline_rounded;
        iconColor = AppColors.secondaryContainer;
        iconBg = AppColors.surfaceContainerLow;
        iconBorder = AppColors.surfaceBorder;
        statusPill = ObpStatusBadge.neutral(label: 'System');
        break;
    }

    return ObpCard(
      backgroundColor:
          item.isRead ? AppColors.surfaceCard : AppColors.surfaceContainer,
      border: Border.all(
        color: item.isRead
            ? AppColors.surfaceBorder
            : AppColors.primary.withValues(alpha: 0.45),
        width: 1.0,
      ),
      onTap: () {
        if (!item.isRead) {
          appState.markNotificationRead(item.id);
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
                        if (!item.isRead) ...[
                          Container(
                            width: 7.0,
                            height: 7.0,
                            margin: const EdgeInsets.only(right: 6.0),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                        Text(
                          item.timeAgo,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                    if (item.actionLabel != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 4.0,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: AppColors.secondaryContainer,
                        ),
                        onPressed: () {
                          if (!item.isRead) {
                            appState.markNotificationRead(item.id);
                          }
                          if (item.actionLabel == 'Update Photo') {
                            Navigator.of(context).pushNamed(AppRoutes.newClaim);
                          } else {
                            appState.setNavigationIndex(1);
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            }
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.actionLabel!,
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.secondaryContainer,
                              ),
                            ),
                            const SizedBox(width: 4.0),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 12.0,
                              color: AppColors.secondaryContainer,
                            ),
                          ],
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
            'You are completely up to date with your fleet alerts.',
            style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

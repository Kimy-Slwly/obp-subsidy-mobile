import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/localization/language_controller.dart';
import '../../core/router/app_routes.dart';
import '../../core/state/app_state.dart';
import '../history/claim_history_screen.dart';
import '../home/home_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/driver_profile_screen.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key});

  static const List<Widget> _pages = [
    HomeScreen(),
    ClaimHistoryScreen(),
    NotificationsScreen(),
    DriverProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final currentIndex = appState.currentNavigationIndex;

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: false,
      body: IndexedStack(
        index: currentIndex,
        children: _pages,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Semantics(
        button: true,
        label: context.tr('submit_fuel_claim'),
        child: FloatingActionButton(
          onPressed: () {
            Navigator.of(context).pushNamed(AppRoutes.newClaim);
          },
          tooltip: context.tr('submit_fuel_claim'),
          backgroundColor: AppColors.brandRed,
          foregroundColor: AppColors.onBrandRed,
          elevation: 3.0,
          focusElevation: 4.0,
          hoverElevation: 4.0,
          highlightElevation: 4.0,
          shape: const CircleBorder(
            side: BorderSide(
              color: AppColors.surfaceCard,
              width: 3.0,
            ),
          ),
          child: const Icon(
            Icons.camera_alt_rounded,
            size: 26.0,
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surfaceCard,
          border: Border(
            top: BorderSide(
              color: AppColors.surfaceBorder,
              width: 1.0,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: AppDimensions.bottomNavHeight,
            child: Row(
              children: [
                Expanded(
                  child: _buildNavTab(
                    context: context,
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: context.tr('nav_home'),
                    isSelected: currentIndex == 0,
                    onTap: () => appState.setNavigationIndex(0),
                  ),
                ),
                Expanded(
                  child: _buildNavTab(
                    context: context,
                    icon: Icons.receipt_long_outlined,
                    activeIcon: Icons.receipt_long_rounded,
                    label: context.tr('nav_claims'),
                    isSelected: currentIndex == 1,
                    onTap: () => appState.setNavigationIndex(1),
                  ),
                ),
                // Clear space reserved for the centered circular camera FAB
                const SizedBox(width: 72.0),
                Expanded(
                  child: _buildNavTab(
                    context: context,
                    icon: Icons.notifications_outlined,
                    activeIcon: Icons.notifications_rounded,
                    label: context.tr('nav_alerts'),
                    isSelected: currentIndex == 2,
                    badgeCount: appState.unreadNotificationCount,
                    onTap: () => appState.setNavigationIndex(2),
                  ),
                ),
                Expanded(
                  child: _buildNavTab(
                    context: context,
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: context.tr('nav_profile'),
                    isSelected: currentIndex == 3,
                    onTap: () => appState.setNavigationIndex(3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavTab({
    required BuildContext context,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    final Color activeColor =
        isSelected ? AppColors.brandRed : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: badgeCount > 0
          ? context.tr(
              'nav_unread_semantics',
              params: {'label': label, 'count': '$badgeCount'},
            )
          : label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: AppDimensions.bottomNavHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 24.0,
                  height: 2.5,
                  margin: const EdgeInsets.only(bottom: 5.0),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.brandRed
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      isSelected ? activeIcon : icon,
                      color: activeColor,
                      size: 22.0,
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        top: -5,
                        right: -8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4.5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.brandRed,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusFull,
                            ),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16.0,
                            minHeight: 16.0,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            badgeCount > 99 ? '99+' : '$badgeCount',
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3.0),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: activeColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

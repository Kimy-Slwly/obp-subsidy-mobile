import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/router/app_routes.dart';
import '../../core/state/app_state.dart';
import '../../models/fuel_claim_model.dart';
import '../../models/quota_model.dart';
import '../../models/user_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/location_service.dart';
import '../../services/vehicle_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/obp_pulse_dot.dart';
import '../../widgets/obp_status_badge.dart';
import '../../widgets/receipt_photo_image.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  NearestStationResult? _nearestStation;
  bool _isLoadingStation = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNearestPump();
    });
  }

  Future<void> _loadNearestPump() async {
    if (_isLoadingStation) return;
    if (mounted) {
      setState(() => _isLoadingStation = true);
    }

    try {
      final result =
          await LocationService.getNearestShellStation(radiusMeters: 5000.0);
      if (mounted) {
        setState(() {
          _nearestStation = result;
          _isLoadingStation = false;
        });
      }
    } catch (e) {
      debugPrint('[HomeScreen] Error loading nearest pump: $e');
      if (mounted) {
        setState(() => _isLoadingStation = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final uid = appState.currentUid;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.crimsonStart,
          backgroundColor: AppColors.surfaceCard,
          onRefresh: () async {
            await _loadNearestPump();
          },
          // 1. Live Driver Profile StreamBuilder (`users/{uid}`)
          child: StreamBuilder<UserModel?>(
            stream: appState.authService.watchUserProfile(uid),
            initialData: appState.user,
            builder: (context, userSnapshot) {
              final user = userSnapshot.data ?? appState.user;

              // 2. Live Assigned Vehicle StreamBuilder (`vehicles/{assignedVehicleID}`)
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
                      vehicleSnapshot.data ?? VehicleModel.empty;

                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.screenMargin,
                      AppDimensions.md,
                      AppDimensions.screenMargin,
                      AppDimensions.bottomScrollClearance,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Header with live unread notification StreamBuilder
                        _buildHeader(context, appState, user, vehicle),
                        const SizedBox(height: AppDimensions.md),

                        // Hero Liquid Glass Card: Vehicle & Fleet-wide SKDS Pool Summary StreamBuilder
                        _buildQuotaCard(appState, vehicle),
                        const SizedBox(height: AppDimensions.mdCompact),

                        // Assigned Lorry Specification Liquid Glass Card
                        _buildAssignedVehicleCard(
                          vehicle,
                          isLoading: vehicleSnapshot.connectionState ==
                                  ConnectionState.waiting &&
                              vehicle.vehicleID.isEmpty,
                        ),
                        const SizedBox(height: AppDimensions.mdCompact),

                        // Vibrant Crimson Red Hero CTA Card: Submit Fuel Claim
                        _buildQuickClaimBanner(context),
                        const SizedBox(height: AppDimensions.mdCompact),

                        // 2-Column Liquid Glass Grid: Live Nearest Pump & Last Odometer
                        _buildFieldDiagnostics(context, vehicle),
                        const SizedBox(height: AppDimensions.lg),

                        // Recent Claims StreamBuilder (`fuelClaims` where `driverID == uid`, ordered by `dateSubmitted` desc, limit 3)
                        _buildRecentClaimsSection(context, appState, user),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppState appState,
    UserModel user,
    VehicleModel vehicle,
  ) {
    final firstName = user.displayName.trim().isNotEmpty
        ? user.displayName.trim().split(' ').first
        : 'Driver';
    final statusLine = vehicle.plateNumber.isNotEmpty
        ? 'Shift Active • ${vehicle.plateNumber}'
        : 'Shift Active • Ong Brothers Petroleum';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const ObpPulseDot(color: AppColors.statusSuccess, size: 8.0),
                  const SizedBox(width: 6.0),
                  Flexible(
                    child: Text(
                      statusLine,
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.statusSuccess,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4.0),
              Text(
                'Hello, $firstName',
                style: AppTypography.headlineLg,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2.0),
              Text(
                'Driver ID: ${user.driverID.isNotEmpty ? user.driverID : user.userID}',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Live Unread Notification Count StreamBuilder (`notifications` where `userID == uid` and `isRead == false`)
            StreamBuilder<int>(
              stream: appState.notificationService.watchUnreadCount(
                uid: user.userID,
                driverID: user.driverID,
              ),
              initialData: appState.unreadNotificationCount,
              builder: (context, unreadSnap) {
                final unreadCount = unreadSnap.data ?? 0;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.notifications_outlined,
                        color: Colors.white,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusMd),
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                      onPressed: () => Navigator.of(context)
                          .pushNamed(AppRoutes.notifications),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(4.0),
                          decoration: BoxDecoration(
                            gradient: AppColors.crimsonGradient,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.background,
                              width: 1.5,
                            ),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18.0,
                            minHeight: 18.0,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$unreadCount',
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(width: 8.0),
            GestureDetector(
              onTap: () => appState.setNavigationIndex(3),
              child: Container(
                width: 44.0,
                height: 44.0,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.12),
                      Colors.white.withValues(alpha: 0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  user.initials,
                  style: AppTypography.labelMd.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAssignedVehicleCard(
    VehicleModel vehicle, {
    bool isLoading = false,
  }) {
    final hasVehicle = vehicle.vehicleID.isNotEmpty || vehicle.plateNumber.isNotEmpty;

    return GlassCard(
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7.0),
                decoration: BoxDecoration(
                  color: AppColors.crimsonMid.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  border: Border.all(
                    color: AppColors.crimsonStart.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.local_shipping_rounded,
                  color: AppColors.crimsonStart,
                  size: 16.0,
                ),
              ),
              const SizedBox(width: 8.0),
              const Expanded(
                child: Text(
                  'Assigned Delivery Lorry',
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              if (hasVehicle)
                ObpStatusBadge.verified(
                  label: vehicle.status.toUpperCase(),
                )
              else
                ObpStatusBadge.warning(
                  label: isLoading ? 'SYNCING' : 'UNASSIGNED',
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.mdCompact),
          Container(
            padding: const EdgeInsets.all(AppDimensions.mdCompact),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.10),
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasVehicle ? vehicle.plateNumber : 'No Lorry Assigned',
                        style: AppTypography.headlineMd.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        hasVehicle
                            ? vehicle.model
                            : 'Check assignedVehicleID in Firestore',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12.0),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Last Odometer',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '${vehicle.lastOdometer} KM',
                      style: AppTypography.monoNumeric.copyWith(
                        color: Colors.white,
                        fontSize: 14.0,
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

  Widget _buildQuotaCard(AppState appState, VehicleModel vehicle) {
    final remaining = vehicle.remainingQuota;
    final limit = vehicle.skdsQuotaLimit;
    final used = vehicle.currentQuotaUsage;
    final percentRemaining = vehicle.remainingPercentage;

    return GlassCard(
      accentColor: AppColors.crimsonStart,
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7.0),
                decoration: BoxDecoration(
                  color: AppColors.crimsonMid.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  border: Border.all(
                    color: AppColors.crimsonStart.withValues(alpha: 0.4),
                  ),
                ),
                child: const Icon(
                  Icons.local_gas_station_rounded,
                  color: AppColors.crimsonStart,
                  size: 16.0,
                ),
              ),
              const SizedBox(width: 8.0),
              const Expanded(
                child: Text(
                  'SKDS 2.0 Diesel Allowance',
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              // Live Fleet-wide SKDS Pool Summary StreamBuilder (sums `currentQuotaUsage` across all `vehicles` against 5,400 L pool)
              StreamBuilder<FleetPoolSummary>(
                stream: appState.vehicleService.watchFleetPoolSummary(),
                builder: (context, poolSnap) {
                  final pool = poolSnap.data;
                  final poolText = pool != null
                      ? 'Pool ${pool.totalUsedLitres.toStringAsFixed(0)} / ${pool.totalPoolLitres.toStringAsFixed(0)} L'
                      : 'Pool 5,400 L';
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusFull),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Text(
                      poolText,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 10.0,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),

          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                remaining.toStringAsFixed(0),
                style: AppTypography.numericDisplay.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  '/ ${limit.toStringAsFixed(0)} L',
                  style: AppTypography.headlineMd.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              ObpStatusBadge(
                label: '${(percentRemaining * 100).toStringAsFixed(0)}% Left',
                backgroundColor: percentRemaining < 0.25 && limit > 0
                    ? AppColors.statusWarningBg
                    : AppColors.statusSuccessBg,
                textColor: percentRemaining < 0.25 && limit > 0
                    ? AppColors.statusWarning
                    : AppColors.statusSuccess,
                borderColor: percentRemaining < 0.25 && limit > 0
                    ? AppColors.statusWarningBorder
                    : AppColors.statusSuccessBorder,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.mdCompact),

          // Crimson Red Liquid Glass Progress Bar
          Container(
            height: 10.0,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.10),
                width: 0.8,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: percentRemaining,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.crimsonGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.crimsonStart.withValues(alpha: 0.5),
                        blurRadius: 8.0,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.mdCompact),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 8.5,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.10),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Used this month: ${used.toStringAsFixed(1)} L',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8.0),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      size: 14.0,
                      color: AppColors.statusSuccess,
                    ),
                    const SizedBox(width: 4.0),
                    Text(
                      'RM ${QuotaModel.defaultSubsidizedRate.toStringAsFixed(2)}/L',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.statusSuccess,
                        fontWeight: FontWeight.w700,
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

  Widget _buildQuickClaimBanner(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.crimsonGradient,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.32),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.crimsonMid.withValues(alpha: 0.38),
            blurRadius: 22.0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          onTap: () => Navigator.of(context).pushNamed(AppRoutes.newClaim),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.md),
            child: Row(
              children: [
                Container(
                  width: 50.0,
                  height: 50.0,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.30),
                    ),
                  ),
                  child: const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 26.0,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Submit Fuel Claim',
                        style: AppTypography.headlineMd.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        'OCR Odometer • GPS Geofence • Watermark Proof',
                        style: AppTypography.bodySm.copyWith(
                          color: Colors.white.withValues(alpha: 0.90),
                          fontSize: 12.0,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8.0),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16.0,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldDiagnostics(BuildContext context, VehicleModel vehicle) {
    final bool isPumpFound =
        _nearestStation != null && _nearestStation!.isFound;

    return Row(
      children: [
        // Liquid Glass Tile 1: Live Nearest Shell Station (5 km Overpass query)
        Expanded(
          child: GlassCard(
            onTap: _loadNearestPump,
            padding: const EdgeInsets.all(AppDimensions.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6.0),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusSm),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: const Icon(
                        Icons.near_me_rounded,
                        color: AppColors.crimsonStart,
                        size: 16.0,
                      ),
                    ),
                    if (_isLoadingStation)
                      const SizedBox(
                        width: 14.0,
                        height: 14.0,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: AppColors.crimsonStart,
                        ),
                      )
                    else if (isPumpFound)
                      ObpStatusBadge.verified(label: 'Ready')
                    else
                      ObpStatusBadge.warning(label: 'Outside 5 km'),
                  ],
                ),
                const SizedBox(height: AppDimensions.mdCompact),
                Text(
                  'Nearest Pump',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  _isLoadingStation
                      ? 'Detecting GPS...'
                      : (_nearestStation?.stationName ?? 'Locating pump...'),
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4.0),
                Text(
                  _isLoadingStation
                      ? 'Scanning 5 km radius'
                      : (_nearestStation?.statusText ?? 'Live GPS check'),
                  style: AppTypography.caption.copyWith(
                    color: isPumpFound
                        ? AppColors.statusSuccess
                        : AppColors.statusWarning,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.gutter),

        // Liquid Glass Tile 2: Live Vehicle Last Odometer
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.all(AppDimensions.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6.0),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusSm),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: const Icon(
                        Icons.speed_rounded,
                        color: AppColors.crimsonStart,
                        size: 16.0,
                      ),
                    ),
                    ObpStatusBadge.verified(label: 'Verified'),
                  ],
                ),
                const SizedBox(height: AppDimensions.mdCompact),
                Text(
                  'Last Odometer',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  '${vehicle.lastOdometer} KM',
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4.0),
                Text(
                  'Firestore Baseline',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentClaimsSection(
    BuildContext context,
    AppState appState,
    UserModel user,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Recent Fuel Claims',
                style: AppTypography.headlineMd,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: () => appState.setNavigationIndex(1),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View All',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.crimsonStart,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4.0),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14.0,
                    color: AppColors.crimsonStart,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),

        // Real-time StreamBuilder on `fuelClaims` where `driverID == uid`, ordered by `dateSubmitted` desc, limit 3
        StreamBuilder<List<FuelClaimModel>>(
          stream: appState.claimService.watchDriverClaims(
            uid: user.userID,
            driverID: user.driverID,
            limit: 3,
          ),
          builder: (context, claimsSnap) {
            if (claimsSnap.connectionState == ConnectionState.waiting &&
                !claimsSnap.hasData) {
              return const GlassCard(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(12.0),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.0,
                      color: AppColors.crimsonStart,
                    ),
                  ),
                ),
              );
            }

            final recentClaims = claimsSnap.data ?? const <FuelClaimModel>[];
            if (recentClaims.isEmpty) {
              return GlassCard(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      'No fuel claims submitted yet.',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              );
            }

            return Column(
              children: recentClaims.map((claim) {
                return Padding(
                  padding: const EdgeInsets.only(
                    bottom: AppDimensions.sm,
                  ),
                  child: GlassCard(
                    onTap: () => _showRecentClaimDialog(context, claim),
                    child: Row(
                      children: [
                        if (claim.receiptPhoto.isNotEmpty)
                          ReceiptPhotoImage(
                            receiptPhoto: claim.receiptPhoto,
                            width: 46.0,
                            height: 46.0,
                            borderRadius:
                                BorderRadius.circular(AppDimensions.radiusMd),
                          )
                        else
                          Container(
                            width: 46.0,
                            height: 46.0,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusMd,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: const Icon(
                              Icons.receipt_long_rounded,
                              color: AppColors.crimsonStart,
                              size: 20.0,
                            ),
                          ),
                        const SizedBox(width: AppDimensions.mdCompact),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                claim.stationName.isNotEmpty
                                    ? claim.stationName
                                    : 'Shell Station',
                                style: AppTypography.labelMd,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                '${claim.dieselLitres.toStringAsFixed(1)} L • ${claim.ocrMileage} KM • ${claim.formattedDate}',
                                style: AppTypography.bodySm.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.0,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            ObpStatusBadge.fromClaimStatus(claim.status),
                            if (claim.isAnomaly) ...[
                              const SizedBox(height: 4.0),
                              ObpStatusBadge.anomaly(label: 'Anomaly'),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  void _showRecentClaimDialog(BuildContext context, FuelClaimModel claim) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          side: const BorderSide(color: AppColors.surfaceBorder),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                claim.claimID,
                style: AppTypography.headlineMd,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8.0),
            ObpStatusBadge.fromClaimStatus(claim.status),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (claim.receiptPhoto.isNotEmpty) ...[
                ReceiptPhotoImage(
                  receiptPhoto: claim.receiptPhoto,
                  height: 180.0,
                  width: double.infinity,
                ),
                const SizedBox(height: 12.0),
              ],
              Text('Station: ${claim.stationName}', style: AppTypography.bodyMd),
              const SizedBox(height: 4.0),
              Text('Date: ${claim.formattedDate}', style: AppTypography.bodySm),
              const SizedBox(height: 4.0),
              Text(
                'Odometer: ${claim.previousOdometer} -> ${claim.ocrMileage} KM (+${claim.distanceTravelled} KM)',
                style: AppTypography.monoNumeric,
              ),
              const SizedBox(height: 4.0),
              Text(
                'Diesel: ${claim.dieselLitres.toStringAsFixed(1)} L (${claim.kmPerLitre.toStringAsFixed(2)} KM/L)',
                style: AppTypography.monoNumeric,
              ),
              if (claim.rejectionReason != null &&
                  claim.rejectionReason!.trim().isNotEmpty) ...[
                const SizedBox(height: 8.0),
                Text(
                  'Rejection Reason: ${claim.rejectionReason}',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.statusError,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

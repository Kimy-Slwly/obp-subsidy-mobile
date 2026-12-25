import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/localization/language_controller.dart';
import '../../core/router/app_routes.dart';
import '../../core/state/app_state.dart';
import '../../models/fuel_claim_model.dart';
import '../../models/quota_model.dart';
import '../../models/user_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/location_service.dart';
import '../../services/vehicle_service.dart';
import '../../widgets/obp_button.dart';
import '../../widgets/obp_card.dart';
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

  String _formatInt(int value) {
    final negative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(',');
      }
    }
    return negative ? '-${buffer.toString()}' : buffer.toString();
  }

  String _statusLabel(BuildContext context, ClaimStatus status) {
    switch (status) {
      case ClaimStatus.approved:
        return context.tr('status_approved');
      case ClaimStatus.pending:
        return context.tr('status_pending');
      case ClaimStatus.rejected:
        return context.tr('status_rejected');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Subscribe to LanguageScope so language switch rebuilds Home immediately
    LanguageScope.of(context);
    final appState = AppStateScope.of(context);
    final uid = appState.currentUid;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.brandRed,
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
                  final vehicle = vehicleSnapshot.data ?? VehicleModel.empty;
                  final isLoadingVehicle =
                      vehicleSnapshot.connectionState ==
                              ConnectionState.waiting &&
                          vehicle.vehicleID.isEmpty;

                  // 3. Live Driver Fuel Claims StreamBuilder (`fuelClaims` where `driverID == uid`)
                  return StreamBuilder<List<FuelClaimModel>>(
                    stream: appState.claimService.watchDriverClaims(
                      uid: user.userID,
                      driverID: user.driverID,
                    ),
                    initialData:
                        appState.claims.isNotEmpty ? appState.claims : null,
                    builder: (context, claimsSnapshot) {
                      final allClaims =
                          claimsSnapshot.data ?? const <FuelClaimModel>[];
                      final recentClaims = allClaims.take(3).toList();
                      final pendingCount = allClaims
                          .where((c) => c.status == ClaimStatus.pending)
                          .length;
                      final validEfficiencyClaims = allClaims
                          .where((c) => c.kmPerLitre > 0)
                          .toList();
                      final double? avgKmPerLitre =
                          validEfficiencyClaims.isEmpty
                              ? null
                              : validEfficiencyClaims.fold<double>(
                                    0.0,
                                    (sum, c) => sum + c.kmPerLitre,
                                  ) /
                                  validEfficiencyClaims.length;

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
                            // Top Driver Header
                            _buildHeader(context, appState, user, vehicle),
                            const SizedBox(height: AppDimensions.md),

                            // SKDS 2.0 Diesel Allowance Card
                            _buildQuotaCard(context, appState, vehicle),
                            const SizedBox(height: AppDimensions.mdCompact),

                            // Assigned Delivery Lorry Card (includes formatted Last Verified odometer)
                            _buildAssignedVehicleCard(
                              context,
                              vehicle,
                              isLoading: isLoadingVehicle,
                            ),
                            const SizedBox(height: AppDimensions.mdCompact),

                            // 2-Column Field Summary: Nearest Pump & Pending Claims
                            _buildUtilityRow(
                              context: context,
                              appState: appState,
                              pendingCount: pendingCount,
                              totalClaimsCount: allClaims.length,
                              avgKmPerLitre: avgKmPerLitre,
                            ),
                            const SizedBox(height: AppDimensions.lg),

                            // Recent Fuel Claims
                            _buildRecentClaimsSection(
                              context: context,
                              appState: appState,
                              claimsSnapshot: claimsSnapshot,
                              recentClaims: recentClaims,
                            ),
                          ],
                        ),
                      );
                    },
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
        : context.tr('home_driver_fallback');
    final statusLine = vehicle.plateNumber.isNotEmpty
        ? context.tr(
            'home_on_shift_plate',
            params: {'plate': vehicle.plateNumber},
          )
        : context.tr('home_on_shift');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8.0,
                    height: 8.0,
                    decoration: const BoxDecoration(
                      color: AppColors.statusSuccess,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Flexible(
                    child: Text(
                      statusLine,
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.statusSuccessText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4.0),
              Text(
                context.tr('home_hello', params: {'name': firstName}),
                style: AppTypography.headlineLg,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2.0),
              Text(
                context.tr(
                  'home_driver_id',
                  params: {
                    'id': user.driverID.isNotEmpty
                        ? user.driverID
                        : user.userID,
                  },
                ),
                style: AppTypography.caption.copyWith(
                  color: AppColors.textOnCanvas,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppDimensions.sm),

        // Unread Notifications Button (>= 48x48dp touch target)
        StreamBuilder<int>(
          stream: appState.notificationService.watchUnreadCount(
            uid: user.userID,
            driverID: user.driverID,
          ),
          initialData: appState.unreadNotificationCount,
          builder: (context, unreadSnap) {
            final unreadCount = unreadSnap.data ?? 0;
            final alertsLabel = context.tr('nav_alerts');
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Semantics(
                  button: true,
                  label: unreadCount > 0
                      ? context.tr(
                          'nav_unread_semantics',
                          params: {
                            'label': alertsLabel,
                            'count': '$unreadCount',
                          },
                        )
                      : alertsLabel,
                  child: Material(
                    color: AppColors.surfaceCard,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      side: const BorderSide(
                        color: AppColors.surfaceBorder,
                        width: 1.0,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context)
                          .pushNamed(AppRoutes.notifications),
                      child: const SizedBox(
                        width: 48.0,
                        height: 48.0,
                        child: Icon(
                          Icons.notifications_outlined,
                          color: AppColors.textPrimary,
                          size: 22.0,
                        ),
                      ),
                    ),
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5.0,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandRed,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusFull,
                        ),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18.0,
                        minHeight: 18.0,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: AppTypography.caption.copyWith(
                          fontSize: 10.0,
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
        const SizedBox(width: AppDimensions.sm),

        // Driver Profile Avatar Button (>= 48x48dp touch target)
        Semantics(
          button: true,
          label: context.tr('home_open_profile'),
          child: Material(
            color: AppColors.surfaceCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              side: const BorderSide(
                color: AppColors.surfaceBorder,
                width: 1.0,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => appState.setNavigationIndex(3),
              child: SizedBox(
                width: 48.0,
                height: 48.0,
                child: Center(
                  child: Text(
                    user.initials,
                    style: AppTypography.labelMd.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuotaCard(
    BuildContext context,
    AppState appState,
    VehicleModel vehicle,
  ) {
    final remaining = vehicle.remainingQuota;
    final limit = vehicle.skdsQuotaLimit;
    final used = vehicle.currentQuotaUsage;
    final percentRemaining = vehicle.remainingPercentage;
    final isLowQuota = percentRemaining < 0.25 && limit > 0;

    return ObpCard(
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32.0,
                height: 32.0,
                decoration: BoxDecoration(
                  color: AppColors.brandRedSoft,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: const Icon(
                  Icons.local_gas_station_rounded,
                  color: AppColors.brandRed,
                  size: 18.0,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text(
                  context.tr('skds_quota_title'),
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              // Live Fleet-wide SKDS Pool Summary (plain text, no pill)
              StreamBuilder<FleetPoolSummary>(
                stream: appState.vehicleService.watchFleetPoolSummary(),
                builder: (context, poolSnap) {
                  final pool = poolSnap.data;
                  final poolText = pool != null
                      ? context.tr(
                          'pool_summary',
                          params: {
                            'used': _formatInt(pool.totalUsedLitres.round()),
                            'total': _formatInt(pool.totalPoolLitres.round()),
                          },
                        )
                      : context.tr('pool_default');
                  return Text(
                    poolText,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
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
                _formatInt(remaining.round()),
                style: AppTypography.numericDisplay,
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  '/ ${_formatInt(limit.round())} L',
                  style: AppTypography.headlineMd.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Text(
                context.tr(
                  'percent_left',
                  params: {
                    'pct': (percentRemaining * 100).toStringAsFixed(0),
                  },
                ),
                style: AppTypography.labelSm.copyWith(
                  color: isLowQuota
                      ? AppColors.brandRed
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.mdCompact),

          // Solid Petroleum Red Progress Bar (flat, zero glow)
          ClipRRect(
            borderRadius: BorderRadius.circular(4.0),
            child: LinearProgressIndicator(
              value: percentRemaining,
              minHeight: 8.0,
              backgroundColor: AppColors.surfaceBorder,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.brandRed,
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          const Divider(height: 1.0, color: AppColors.divider),
          const SizedBox(height: AppDimensions.mdCompact),

          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'used_this_month',
                    params: {'litres': used.toStringAsFixed(1)},
                  ),
                  style: AppTypography.bodySm,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Text(
                'RM ${QuotaModel.defaultSubsidizedRate.toStringAsFixed(2)}/L',
                style: AppTypography.labelSm.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAssignedVehicleCard(
    BuildContext context,
    VehicleModel vehicle, {
    bool isLoading = false,
  }) {
    final hasVehicle =
        vehicle.vehicleID.isNotEmpty || vehicle.plateNumber.isNotEmpty;
    final String statusLabel;
    if (hasVehicle) {
      statusLabel = vehicle.status.toLowerCase() == 'active'
          ? context.tr('active')
          : (vehicle.status.trim().isNotEmpty
              ? '${vehicle.status[0].toUpperCase()}${vehicle.status.substring(1).toLowerCase()}'
              : context.tr('active'));
    } else {
      statusLabel =
          isLoading ? context.tr('syncing') : context.tr('unassigned');
    }

    return ObpCard(
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32.0,
                height: 32.0,
                decoration: BoxDecoration(
                  color: AppColors.brandRedSoft,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: const Icon(
                  Icons.local_shipping_rounded,
                  color: AppColors.brandRed,
                  size: 18.0,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text(
                  context.tr('assigned_lorry_title'),
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8.0,
                    height: 8.0,
                    decoration: BoxDecoration(
                      color: hasVehicle
                          ? AppColors.statusSuccess
                          : AppColors.textSecondary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Text(
                    statusLabel,
                    style: AppTypography.labelSm.copyWith(
                      color: hasVehicle
                          ? AppColors.statusSuccessText
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.mdCompact),
          const Divider(height: 1.0, color: AppColors.divider),
          const SizedBox(height: AppDimensions.mdCompact),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasVehicle
                          ? vehicle.plateNumber
                          : context.tr('no_lorry_assigned'),
                      style: AppTypography.headlineMd,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      hasVehicle
                          ? vehicle.model
                          : context.tr('contact_dispatch_lorry'),
                      style: AppTypography.bodySm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.mdCompact),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    context.tr('last_verified'),
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    '${_formatInt(vehicle.lastOdometer)} km',
                    style: AppTypography.labelLg.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUtilityRow({
    required BuildContext context,
    required AppState appState,
    required int pendingCount,
    required int totalClaimsCount,
    required double? avgKmPerLitre,
  }) {
    final bool isPumpFound =
        _nearestStation != null && _nearestStation!.isFound;

    final String pumpPrimaryText;
    if (_isLoadingStation) {
      pumpPrimaryText = context.tr('checking_gps');
    } else if (_nearestStation == null) {
      pumpPrimaryText = context.tr('tap_to_check');
    } else if (!isPumpFound) {
      pumpPrimaryText = context.tr('no_shell_within_5km');
    } else {
      pumpPrimaryText = _nearestStation!.stationName;
    }

    final String pumpSecondaryText = _isLoadingStation
        ? context.tr('scanning_5km')
        : (isPumpFound
            ? context.tr(
                'km_away',
                params: {'km': _nearestStation!.distanceKm.toStringAsFixed(1)},
              )
            : context.tr('tap_locate_shell'));

    final String pendingSubtext;
    if (pendingCount > 0) {
      pendingSubtext = context.tr('awaiting_approval');
    } else if (avgKmPerLitre != null) {
      pendingSubtext = context.tr(
        'avg_efficiency',
        params: {'kmpl': avgKmPerLitre.toStringAsFixed(1)},
      );
    } else if (totalClaimsCount > 0) {
      pendingSubtext = context.tr('all_claims_settled');
    } else {
      pendingSubtext = context.tr('no_claims_submitted');
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left Card: Nearest Shell Pump (live 5 km Overpass lookup)
          Expanded(
            child: ObpCard(
              onTap: _loadNearestPump,
              padding: const EdgeInsets.all(AppDimensions.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('nearest_pump'),
                          style: AppTypography.labelSm,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      if (_isLoadingStation)
                        const SizedBox(
                          width: 14.0,
                          height: 14.0,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: AppColors.brandRed,
                          ),
                        )
                      else
                        Container(
                          width: 8.0,
                          height: 8.0,
                          decoration: BoxDecoration(
                            color: isPumpFound
                                ? AppColors.statusSuccess
                                : AppColors.textSecondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    pumpPrimaryText,
                    style: AppTypography.labelLg,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    pumpSecondaryText,
                    style: AppTypography.caption.copyWith(
                      color: isPumpFound
                          ? AppColors.statusSuccessText
                          : AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.gutter),

          // Right Card: Pending Claims
          Expanded(
            child: ObpCard(
              onTap: () => appState.setNavigationIndex(1),
              padding: const EdgeInsets.all(AppDimensions.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('pending_claims'),
                          style: AppTypography.labelSm,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (pendingCount > 0) ...[
                        const SizedBox(width: 6.0),
                        Container(
                          width: 8.0,
                          height: 8.0,
                          decoration: const BoxDecoration(
                            color: AppColors.brandRed,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    '$pendingCount',
                    style: AppTypography.headlineLg.copyWith(
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    pendingSubtext,
                    style: AppTypography.caption.copyWith(
                      color: pendingCount > 0
                          ? AppColors.brandRed
                          : AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentClaimsSection({
    required BuildContext context,
    required AppState appState,
    required AsyncSnapshot<List<FuelClaimModel>> claimsSnapshot,
    required List<FuelClaimModel> recentClaims,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                context.tr('recent_fuel_claims'),
                style: AppTypography.headlineMd,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: () => appState.setNavigationIndex(1),
              style: TextButton.styleFrom(
                minimumSize: const Size(48.0, 48.0),
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: Text(
                context.tr('view_all'),
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.brandRedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.xs),

        if (claimsSnapshot.hasError)
          ObpCard(
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.statusError,
                  size: 20.0,
                ),
                const SizedBox(width: AppDimensions.mdCompact),
                Expanded(
                  child: Text(
                    context.tr('claims_load_error'),
                    style: AppTypography.bodySm,
                  ),
                ),
              ],
            ),
          )
        else if (claimsSnapshot.connectionState == ConnectionState.waiting &&
            !claimsSnapshot.hasData)
          ObpCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 18.0,
                  height: 18.0,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                    color: AppColors.brandRed,
                  ),
                ),
                const SizedBox(width: 10.0),
                Text(
                  context.tr('claims_loading'),
                  style: AppTypography.bodySm,
                ),
              ],
            ),
          )
        else if (recentClaims.isEmpty)
          ObpCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                context.tr('home_empty_claims'),
                style: AppTypography.bodySm,
              ),
            ),
          )
        else
          ObpCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: List.generate(recentClaims.length, (index) {
                final claim = recentClaims[index];
                return Column(
                  children: [
                    if (index > 0)
                      const Divider(height: 1.0, color: AppColors.divider),
                    _buildRecentClaimRow(context, claim),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildRecentClaimRow(BuildContext context, FuelClaimModel claim) {
    final Color statusColor;
    final Color dotColor;
    switch (claim.status) {
      case ClaimStatus.approved:
        statusColor = AppColors.statusSuccessText;
        dotColor = AppColors.statusSuccess;
        break;
      case ClaimStatus.pending:
        statusColor = AppColors.statusWarningText;
        dotColor = AppColors.statusWarning;
        break;
      case ClaimStatus.rejected:
        statusColor = AppColors.statusError;
        dotColor = AppColors.statusError;
        break;
    }

    return InkWell(
      onTap: () => _showRecentClaimDialog(context, claim),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: 14.0,
        ),
        child: Row(
          children: [
            if (claim.receiptPhoto.isNotEmpty)
              ReceiptPhotoImage(
                receiptPhoto: claim.receiptPhoto,
                width: 44.0,
                height: 44.0,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              )
            else
              Container(
                width: 44.0,
                height: 44.0,
                decoration: BoxDecoration(
                  color: AppColors.brandRedSoft,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.brandRed,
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
                        : context.tr('shell_station_fallback'),
                    style: AppTypography.labelMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    '${claim.dieselLitres.toStringAsFixed(1)} L · ${_formatInt(claim.ocrMileage)} km · ${claim.formattedDate}',
                    style: AppTypography.caption,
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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (claim.status == ClaimStatus.rejected)
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 14.0,
                        color: AppColors.statusError,
                      )
                    else
                      Container(
                        width: 7.0,
                        height: 7.0,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    const SizedBox(width: 5.0),
                    Text(
                      _statusLabel(context, claim.status),
                      style: AppTypography.labelSm.copyWith(color: statusColor),
                    ),
                  ],
                ),
                if (claim.isAnomaly) ...[
                  const SizedBox(height: 3.0),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 13.0,
                        color: AppColors.statusError,
                      ),
                      const SizedBox(width: 3.0),
                      Text(
                        context.tr('status_anomaly'),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.statusError,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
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
                claim.stationName.isNotEmpty
                    ? claim.stationName
                    : claim.claimID,
                style: AppTypography.headlineMd,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8.0),
            Text(
              _statusLabel(ctx, claim.status),
              style: AppTypography.labelSm.copyWith(
                color: claim.status == ClaimStatus.approved
                    ? AppColors.statusSuccessText
                    : (claim.status == ClaimStatus.rejected
                        ? AppColors.statusError
                        : AppColors.statusWarningText),
              ),
            ),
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
              Text(
                ctx.tr('detail_date', params: {'date': claim.formattedDate}),
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: 6.0),
              Text(
                ctx.tr(
                  'detail_odometer_range',
                  params: {
                    'prev': _formatInt(claim.previousOdometer),
                    'curr': _formatInt(claim.ocrMileage),
                    'delta': _formatInt(claim.distanceTravelled),
                  },
                ),
                style: AppTypography.monoNumeric,
              ),
              const SizedBox(height: 6.0),
              Text(
                ctx.tr(
                  'detail_diesel_eff',
                  params: {
                    'litres': claim.dieselLitres.toStringAsFixed(1),
                    'kmpl': claim.kmPerLitre.toStringAsFixed(2),
                  },
                ),
                style: AppTypography.monoNumeric,
              ),
              if (claim.isAnomaly && claim.anomalyReason.isNotEmpty) ...[
                const SizedBox(height: 8.0),
                Text(
                  ctx.tr(
                    'detail_flagged',
                    params: {'reason': claim.anomalyReason},
                  ),
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.statusError,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (claim.rejectionReason != null &&
                  claim.rejectionReason!.trim().isNotEmpty) ...[
                const SizedBox(height: 8.0),
                Text(
                  ctx.tr(
                    'detail_rejection_reason',
                    params: {'reason': claim.rejectionReason!},
                  ),
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.statusError,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          ObpButton(
            label: ctx.tr('close'),
            variant: ObpButtonVariant.outline,
            height: 48.0,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }
}

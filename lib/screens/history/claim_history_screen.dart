import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/state/app_state.dart';
import '../../models/fuel_claim_model.dart';
import '../../widgets/obp_button.dart';
import '../../widgets/obp_card.dart';
import '../../widgets/obp_status_badge.dart';

class MonthFilterOption {
  final String label;
  final int? year;
  final int? month;

  const MonthFilterOption({
    required this.label,
    this.year,
    this.month,
  });

  bool get isAll => year == null || month == null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MonthFilterOption &&
          runtimeType == other.runtimeType &&
          label == other.label &&
          year == other.year &&
          month == other.month;

  @override
  int get hashCode => label.hashCode ^ year.hashCode ^ month.hashCode;
}

class ClaimHistoryScreen extends StatefulWidget {
  const ClaimHistoryScreen({super.key});

  @override
  State<ClaimHistoryScreen> createState() => _ClaimHistoryScreenState();
}

class _ClaimHistoryScreenState extends State<ClaimHistoryScreen> {
  late final List<MonthFilterOption> _monthOptions;
  late MonthFilterOption _selectedMonth;
  ClaimStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _initMonthOptions();
  }

  void _initMonthOptions() {
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final now = DateTime.now();
    _monthOptions = [
      const MonthFilterOption(label: 'All'),
    ];

    for (int i = 0; i < 4; i++) {
      int y = now.year;
      int m = now.month - i;
      while (m <= 0) {
        m += 12;
        y -= 1;
      }
      _monthOptions.add(
        MonthFilterOption(
          label: '${monthNames[m - 1]} $y',
          year: y,
          month: m,
        ),
      );
    }

    _selectedMonth = _monthOptions[1];
  }

  void _showFilterBottomSheet() {
    ClaimStatus? tempStatus = _selectedStatus;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXl),
        ),
        side: BorderSide(color: AppColors.surfaceBorder, width: 1.0),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenMargin,
                  vertical: AppDimensions.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40.0,
                        height: 4.0,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceBorder,
                          borderRadius: BorderRadius.circular(2.0),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Filter by Status',
                          style: AppTypography.headlineMd,
                        ),
                        if (tempStatus != null)
                          TextButton(
                            onPressed: () {
                              setModalState(() => tempStatus = null);
                            },
                            child: Text(
                              'Reset',
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.statusError,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    Text(
                      'Showing claims for ${_selectedMonth.label}. Filter by approval state:',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),
                    _buildStatusFilterOption(
                      title: 'All Statuses',
                      subtitle: 'Show approved, pending, and rejected claims',
                      icon: Icons.all_inclusive_rounded,
                      color: AppColors.secondaryContainer,
                      isSelected: tempStatus == null,
                      onTap: () => setModalState(() => tempStatus = null),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    _buildStatusFilterOption(
                      title: 'Approved',
                      subtitle:
                          'Approved & credited to subsidized diesel balance',
                      icon: Icons.check_circle_rounded,
                      color: AppColors.statusSuccess,
                      isSelected: tempStatus == ClaimStatus.approved,
                      onTap: () => setModalState(
                        () => tempStatus = ClaimStatus.approved,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    _buildStatusFilterOption(
                      title: 'Pending Review',
                      subtitle:
                          'Waiting for manager verification on web dashboard',
                      icon: Icons.schedule_rounded,
                      color: AppColors.statusWarning,
                      isSelected: tempStatus == ClaimStatus.pending,
                      onTap: () => setModalState(
                        () => tempStatus = ClaimStatus.pending,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    _buildStatusFilterOption(
                      title: 'Rejected',
                      subtitle: 'Requires receipt re-upload or clarification',
                      icon: Icons.cancel_rounded,
                      color: AppColors.statusError,
                      isSelected: tempStatus == ClaimStatus.rejected,
                      onTap: () => setModalState(
                        () => tempStatus = ClaimStatus.rejected,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.lg),
                    ObpButton(
                      label: 'Apply Filter',
                      icon: Icons.done_rounded,
                      onPressed: () {
                        setState(() {
                          _selectedStatus = tempStatus;
                        });
                        Navigator.of(ctx).pop();
                      },
                    ),
                    const SizedBox(height: AppDimensions.sm),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatusFilterOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color:
          isSelected ? AppColors.surfaceContainerHigh : AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryContainer
                  : AppColors.surfaceBorder,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Icon(icon, color: color, size: 20.0),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.labelMd.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      subtitle,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.secondaryContainer,
                  size: 20.0,
                )
              else
                Container(
                  width: 20.0,
                  height: 20.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.surfaceBorder,
                      width: 1.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final allClaims = appState.claims;

    final filteredClaims = allClaims.where((c) {
      if (!_selectedMonth.isAll) {
        if (c.createdAt.year != _selectedMonth.year ||
            c.createdAt.month != _selectedMonth.month) {
          return false;
        }
      }

      if (_selectedStatus != null) {
        if (c.status != _selectedStatus) {
          return false;
        }
      }

      return true;
    }).toList();

    final totalLiters =
        filteredClaims.fold<double>(0.0, (acc, c) => acc + c.liters);
    final totalSpend =
        filteredClaims.fold<double>(0.0, (acc, c) => acc + c.totalAmount);

    final String sectionTitle;
    if (_selectedMonth.isAll) {
      sectionTitle = _selectedStatus == null
          ? 'All Logged Claims'
          : 'All ${_selectedStatus!.label} Claims';
    } else {
      sectionTitle = _selectedStatus == null
          ? '${_selectedMonth.label} Claims'
          : '${_selectedMonth.label} • ${_selectedStatus!.label}';
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Claim History'),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: Icon(
                  _selectedStatus != null
                      ? Icons.filter_alt_rounded
                      : Icons.tune_rounded,
                  color: _selectedStatus != null
                      ? AppColors.secondaryContainer
                      : AppColors.textPrimary,
                ),
                tooltip: 'Filter Claims by Status',
                onPressed: _showFilterBottomSheet,
              ),
              if (_selectedStatus != null)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 8.0,
                    height: 8.0,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(
            top: AppDimensions.sm,
            bottom: AppDimensions.bottomScrollClearance,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenMargin,
                ),
                child: _buildStatsSummary(
                  totalLiters,
                  totalSpend,
                  filteredClaims.length,
                ),
              ),
              const SizedBox(height: AppDimensions.mdCompact),

              _buildMonthSelector(),
              const SizedBox(height: AppDimensions.md),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenMargin,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        sectionTitle,
                        style: AppTypography.headlineMd,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    Text(
                      '${filteredClaims.length} ${filteredClaims.length == 1 ? "record" : "records"}',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.sm),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenMargin,
                ),
                child: filteredClaims.isNotEmpty
                    ? ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredClaims.length,
                        separatorBuilder: (ctx, i) =>
                            const SizedBox(height: AppDimensions.mdCompact),
                        itemBuilder: (ctx, i) {
                          final claim = filteredClaims[i];
                          return _buildClaimItemCard(claim);
                        },
                      )
                    : _buildEmptyState(),
              ),

              const SizedBox(height: AppDimensions.lg),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenMargin,
                ),
                child: _buildAuditNotice(),
              ),
              const SizedBox(height: AppDimensions.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSummary(double totalLiters, double totalSpend, int count) {
    return ObpCard(
      accentColor: AppColors.primaryContainer,
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Volume', style: AppTypography.labelSm),
                    const SizedBox(height: 2.0),
                    Text(
                      '${totalLiters.toStringAsFixed(1)} L',
                      style: AppTypography.headlineLg.copyWith(
                        color: AppColors.secondaryContainer,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(width: 1.0, height: 38.0, color: AppColors.divider),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Value', style: AppTypography.labelSm),
                      const SizedBox(height: 2.0),
                      Text(
                        'RM ${totalSpend.toStringAsFixed(2)}',
                        style: AppTypography.headlineLg.copyWith(
                          color: AppColors.textPrimary,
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
          const SizedBox(height: AppDimensions.mdCompact),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10.0,
              vertical: 6.0,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: AppColors.surfaceBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'SKDS Subsidized Diesel (Euro 5 B10)',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8.0),
                Text(
                  '$count ${count == 1 ? "Claim" : "Claims"} ${_selectedMonth.isAll ? "Total" : "in ${_selectedMonth.label}"}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.statusSuccess,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSelector() {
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
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          primary: false,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.screenMargin,
          ),
          clipBehavior: Clip.none,
          itemCount: _monthOptions.length,
          separatorBuilder: (ctx, i) => const SizedBox(width: 8.0),
          itemBuilder: (ctx, i) {
            final opt = _monthOptions[i];
            final isSelected = opt == _selectedMonth;

            return Builder(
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
                              color:
                                  AppColors.crimsonMid.withValues(alpha: 0.35),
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
                        setState(() => _selectedMonth = opt);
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
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isSelected) ...[
                                const Icon(
                                  Icons.calendar_month_rounded,
                                  size: 14.0,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6.0),
                              ],
                              Text(
                                opt.label,
                                style: AppTypography.labelSm.copyWith(
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final monthText =
        _selectedMonth.isAll ? 'all recorded history' : _selectedMonth.label;
    final filterDesc = _selectedStatus == null
        ? 'No fuel claims found for $monthText.'
        : 'No ${_selectedStatus!.label.toLowerCase()} claims found for $monthText.';

    return ObpCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.lg,
        vertical: AppDimensions.xl,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56.0,
              height: 56.0,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surfaceBorder),
              ),
              child: const Icon(
                Icons.receipt_long_outlined,
                size: 26.0,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              'No Fuel Claims Found',
              style: AppTypography.headlineMd.copyWith(
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6.0),
            Text(
              filterDesc,
              style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            if (!_selectedMonth.isAll || _selectedStatus != null) ...[
              const SizedBox(height: AppDimensions.md),
              OutlinedButton.icon(
                icon: const Icon(Icons.clear_all_rounded, size: 16.0),
                label: const Text(
                  'Reset All Filters',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.secondaryContainer,
                  side: const BorderSide(color: AppColors.surfaceBorder),
                ),
                onPressed: () {
                  setState(() {
                    _selectedMonth = _monthOptions[0];
                    _selectedStatus = null;
                  });
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildClaimItemCard(FuelClaimModel claim) {
    return ObpCard(
      onTap: () => _showClaimDetailsDialog(claim),
      border: Border.all(
        color: claim.isAnomaly
            ? AppColors.statusErrorBorder
            : AppColors.surfaceBorder,
        width: 1.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      claim.stationName,
                      style: AppTypography.labelMd,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '${claim.claimId} • ${claim.formattedDate}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ObpStatusBadge.fromClaimStatus(claim.status),
                  if (claim.isAnomaly) ...[
                    const SizedBox(height: 4.0),
                    ObpStatusBadge.anomaly(label: 'Anomaly Flagged'),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.mdCompact),
          Container(
            padding: const EdgeInsets.all(10.0),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: AppColors.surfaceBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Volume', style: AppTypography.caption),
                      const SizedBox(height: 2.0),
                      Text(
                        '${claim.liters.toStringAsFixed(1)} L',
                        style: AppTypography.monoNumeric.copyWith(
                          color: AppColors.secondaryContainer,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Subsidized', style: AppTypography.caption),
                      const SizedBox(height: 2.0),
                      Text(
                        'RM ${claim.totalAmount.toStringAsFixed(2)}',
                        style: AppTypography.monoNumeric.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Odometer', style: AppTypography.caption),
                      const SizedBox(height: 2.0),
                      Text(
                        '${claim.odometerKm} KM',
                        style: AppTypography.monoNumeric.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8.0),
          Row(
            children: [
              Icon(
                claim.locationVerified
                    ? Icons.verified_rounded
                    : Icons.location_off_rounded,
                size: 13.0,
                color: claim.locationVerified
                    ? AppColors.statusSuccess
                    : AppColors.statusWarning,
              ),
              const SizedBox(width: 4.0),
              Expanded(
                child: Text(
                  claim.isAnomaly && claim.anomalyReason != null
                      ? claim.anomalyReason!
                      : '${claim.locationVerified ? "GPS Geofence Match" : "Unverified GPS"} • Receipt Attached${claim.kmPerLitre != null ? " • ${claim.kmPerLitre!.toStringAsFixed(1)} KM/L" : ""}',
                  style: AppTypography.caption.copyWith(
                    color: claim.isAnomaly
                        ? AppColors.statusError
                        : AppColors.textMuted,
                    fontSize: 11.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4.0),
              const Icon(
                Icons.chevron_right_rounded,
                size: 16.0,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showClaimDetailsDialog(FuelClaimModel claim) {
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
                claim.claimId,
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
              if (claim.isAnomaly) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12.0),
                  padding: const EdgeInsets.all(10.0),
                  decoration: BoxDecoration(
                    color: AppColors.statusErrorBg,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: AppColors.statusErrorBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ObpStatusBadge.anomaly(label: 'Anomaly Flagged'),
                      if (claim.anomalyReason != null) ...[
                        const SizedBox(height: 6.0),
                        Text(
                          claim.anomalyReason!,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.statusError,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              Text('Station: ${claim.stationName}', style: AppTypography.bodyMd),
              const SizedBox(height: 4.0),
              Text('Timestamp: ${claim.formattedDate}', style: AppTypography.bodySm),
              const SizedBox(height: 4.0),
              Text(
                'Assigned Lorry: ${claim.vehiclePlate}',
                style: AppTypography.bodySm,
              ),
              const Divider(height: 24.0, color: AppColors.divider),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Volume Pumped:', style: AppTypography.bodySm),
                  Text(
                    '${claim.liters.toStringAsFixed(1)} L @ RM${claim.ratePerLiter.toStringAsFixed(2)}',
                    style: AppTypography.monoNumeric,
                  ),
                ],
              ),
              const SizedBox(height: 6.0),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Subsidy:', style: AppTypography.bodySm),
                  Text(
                    'RM ${claim.totalAmount.toStringAsFixed(2)}',
                    style: AppTypography.headlineMd.copyWith(
                      color: AppColors.secondaryContainer,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6.0),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Odometer Verified:', style: AppTypography.bodySm),
                  Text(
                    '${claim.odometerKm} KM',
                    style: AppTypography.monoNumeric,
                  ),
                ],
              ),
              if (claim.kmPerLitre != null) ...[
                const SizedBox(height: 6.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Efficiency Ratio:', style: AppTypography.bodySm),
                    Text(
                      '${claim.kmPerLitre!.toStringAsFixed(2)} KM/L',
                      style: AppTypography.monoNumeric,
                    ),
                  ],
                ),
              ],
              if (claim.gpsAddress != null) ...[
                const SizedBox(height: 8.0),
                Text(
                  'GPS: ${claim.gpsAddress}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              if (claim.managerFeedback != null &&
                  claim.managerFeedback!.isNotEmpty) ...[
                const Divider(height: 24.0, color: AppColors.divider),
                Text(
                  'Manager Feedback:',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.secondaryContainer,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(claim.managerFeedback!, style: AppTypography.bodySm),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Close'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditNotice() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_done_outlined,
            size: 14.0,
            color: AppColors.textHint,
          ),
          const SizedBox(width: 6.0),
          Flexible(
            child: Text(
              'All claims cryptographically synced with Firebase Cloud.',
              style: AppTypography.caption.copyWith(color: AppColors.textHint),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

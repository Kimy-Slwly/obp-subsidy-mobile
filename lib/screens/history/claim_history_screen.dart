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
import '../../widgets/receipt_photo_image.dart';

class ClaimHistoryScreen extends StatefulWidget {
  const ClaimHistoryScreen({super.key});

  @override
  State<ClaimHistoryScreen> createState() => _ClaimHistoryScreenState();
}

class _ClaimHistoryScreenState extends State<ClaimHistoryScreen> {
  // null = All, or ClaimStatus.pending / approved / rejected
  ClaimStatus? _selectedStatus;

  static const List<({String label, ClaimStatus? status})> _statusFilters = [
    (label: 'All', status: null),
    (label: 'Pending', status: ClaimStatus.pending),
    (label: 'Approved', status: ClaimStatus.approved),
    (label: 'Rejected', status: ClaimStatus.rejected),
  ];

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final user = appState.user;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Claim History'),
      ),
      body: SafeArea(
        bottom: false,
        // Real-time StreamBuilder on `fuelClaims` filtered by `driverID == uid`
        child: StreamBuilder<List<FuelClaimModel>>(
          stream: appState.claimService.watchDriverClaims(
            uid: user.userID,
            driverID: user.driverID,
          ),
          builder: (context, snapshot) {
            final allClaims = snapshot.data ?? const <FuelClaimModel>[];

            final filteredClaims = _selectedStatus == null
                ? allClaims
                : allClaims
                    .where((c) => c.status == _selectedStatus)
                    .toList();

            final totalLiters = filteredClaims.fold<double>(
              0.0,
              (acc, c) => acc + c.dieselLitres,
            );
            final totalSpend = filteredClaims.fold<double>(
              0.0,
              (acc, c) => acc + c.totalAmount,
            );

            final String sectionTitle = _selectedStatus == null
                ? 'All Logged Claims'
                : '${_selectedStatus!.label} Claims';

            return SingleChildScrollView(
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

                  // Status Filter Chips: All, Pending, Approved, Rejected
                  _buildStatusFilterChips(allClaims),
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
                    child: snapshot.connectionState ==
                                ConnectionState.waiting &&
                            !snapshot.hasData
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
                        : filteredClaims.isNotEmpty
                            ? ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: filteredClaims.length,
                                separatorBuilder: (ctx, i) => const SizedBox(
                                  height: AppDimensions.mdCompact,
                                ),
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
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatsSummary(double totalLiters, double totalSpend, int count) {
    return ObpCard(
      accentColor: AppColors.crimsonStart,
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
                        color: Colors.white,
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
                      const Text(
                        'Subsidized Value',
                        style: AppTypography.labelSm,
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        'RM ${totalSpend.toStringAsFixed(2)}',
                        style: AppTypography.headlineLg.copyWith(
                          color: Colors.white,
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
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: AppColors.surfaceBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'SKDS Subsidized Diesel (RM 2.15/L)',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8.0),
                Text(
                  '$count ${count == 1 ? "Claim" : "Claims"}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.statusSuccess,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilterChips(List<FuelClaimModel> allClaims) {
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
          itemCount: _statusFilters.length,
          separatorBuilder: (ctx, i) => const SizedBox(width: 8.0),
          itemBuilder: (ctx, i) {
            final opt = _statusFilters[i];
            final isSelected = opt.status == _selectedStatus;
            final count = opt.status == null
                ? allClaims.length
                : allClaims.where((c) => c.status == opt.status).length;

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
                        setState(() => _selectedStatus = opt.status);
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
                            '${opt.label} ($count)',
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
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final filterDesc = _selectedStatus == null
        ? 'No fuel claims found in Cloud Firestore for your account.'
        : 'No ${_selectedStatus!.label.toLowerCase()} claims found.';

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
                color: Colors.white.withValues(alpha: 0.06),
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
            const Text(
              'No Fuel Claims Found',
              style: AppTypography.headlineMd,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6.0),
            Text(
              filterDesc,
              style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            if (_selectedStatus != null) ...[
              const SizedBox(height: AppDimensions.md),
              OutlinedButton.icon(
                icon: const Icon(Icons.clear_all_rounded, size: 16.0),
                label: const Text(
                  'Show All Claims',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.crimsonStart,
                  side: const BorderSide(color: AppColors.surfaceBorder),
                ),
                onPressed: () {
                  setState(() => _selectedStatus = null);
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
              if (claim.receiptPhoto.isNotEmpty) ...[
                ReceiptPhotoImage(
                  receiptPhoto: claim.receiptPhoto,
                  width: 52.0,
                  height: 52.0,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusSm),
                ),
                const SizedBox(width: AppDimensions.mdCompact),
              ],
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
                      '${claim.plateNumber} • ${claim.formattedDate}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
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
              color: Colors.black.withValues(alpha: 0.28),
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
                      const Text('Diesel', style: AppTypography.caption),
                      const SizedBox(height: 2.0),
                      Text(
                        '${claim.dieselLitres.toStringAsFixed(1)} L',
                        style: AppTypography.monoNumeric.copyWith(
                          color: Colors.white,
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
                      const Text('Odometer', style: AppTypography.caption),
                      const SizedBox(height: 2.0),
                      Text(
                        '${claim.ocrMileage} KM',
                        style: AppTypography.monoNumeric.copyWith(
                          color: Colors.white,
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
                      const Text('Efficiency', style: AppTypography.caption),
                      const SizedBox(height: 2.0),
                      Text(
                        '${claim.kmPerLitre.toStringAsFixed(2)} KM/L',
                        style: AppTypography.monoNumeric.copyWith(
                          color: (claim.kmPerLitre >= 2.0 &&
                                  claim.kmPerLitre <= 8.0)
                              ? AppColors.statusSuccess
                              : AppColors.statusWarning,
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
                    : Icons.warning_amber_rounded,
                size: 13.0,
                color: claim.locationVerified
                    ? AppColors.statusSuccess
                    : AppColors.statusWarning,
              ),
              const SizedBox(width: 4.0),
              Expanded(
                child: Text(
                  claim.status == ClaimStatus.rejected &&
                          claim.rejectionReason != null &&
                          claim.rejectionReason!.isNotEmpty
                      ? 'Rejected: ${claim.rejectionReason}'
                      : (claim.isAnomaly && claim.anomalyReason.isNotEmpty
                          ? claim.anomalyReason
                          : '${claim.geofenceStatus} • +${claim.distanceTravelled} KM delta • OCR ${claim.ocrConfidencePercent.toStringAsFixed(0)}%'),
                  style: AppTypography.caption.copyWith(
                    color: (claim.status == ClaimStatus.rejected ||
                            claim.isAnomaly)
                        ? AppColors.statusError
                        : AppColors.textSecondary,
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
              // Watermarked Photo rendered via ReceiptPhotoImage (Base64 Image.memory or Image.network fallback)
              if (claim.receiptPhoto.isNotEmpty) ...[
                ReceiptPhotoImage(
                  receiptPhoto: claim.receiptPhoto,
                  height: 200.0,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                const SizedBox(height: 12.0),
              ],

              if (claim.status == ClaimStatus.rejected &&
                  claim.rejectionReason != null &&
                  claim.rejectionReason!.trim().isNotEmpty) ...[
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
                      Text(
                        'Manager Rejection Reason:',
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.statusError,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        claim.rejectionReason!,
                        style: AppTypography.bodySm.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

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
                      if (claim.anomalyReason.isNotEmpty) ...[
                        const SizedBox(height: 6.0),
                        Text(
                          claim.anomalyReason,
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
              Text(
                'Geofence Status: ${claim.geofenceStatus}',
                style: AppTypography.bodySm.copyWith(
                  color: claim.locationVerified
                      ? AppColors.statusSuccess
                      : AppColors.statusWarning,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                'Submitted: ${claim.formattedDate}',
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: 4.0),
              Text(
                'Lorry Plate: ${claim.plateNumber}',
                style: AppTypography.bodySm,
              ),
              const Divider(height: 22.0, color: AppColors.divider),

              _buildDetailRow(
                'Previous Odometer:',
                '${claim.previousOdometer} KM',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                'Scanned Odometer:',
                '${claim.ocrMileage} KM',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                'Distance Delta:',
                '+${claim.distanceTravelled} KM',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                'Diesel Pumped:',
                '${claim.dieselLitres.toStringAsFixed(1)} L',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                'Fuel Efficiency:',
                '${claim.kmPerLitre.toStringAsFixed(2)} KM/L',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                'OCR Confidence:',
                '${claim.ocrConfidencePercent.toStringAsFixed(1)}%',
              ),
              if (claim.gpsLocation.isNotEmpty) ...[
                const SizedBox(height: 8.0),
                Text(
                  'GPS Address: ${claim.gpsLocation} (${claim.latitude.toStringAsFixed(5)}, ${claim.longitude.toStringAsFixed(5)})',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          ObpButton(
            label: 'Close',
            height: 44.0,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodySm),
        Text(value, style: AppTypography.monoNumeric),
      ],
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
              'Synced live with Cloud Firestore (fuelClaims).',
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

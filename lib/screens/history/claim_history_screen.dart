import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/localization/language_controller.dart';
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

  static const List<({String labelKey, ClaimStatus? status})> _statusFilters = [
    (labelKey: 'filter_all', status: null),
    (labelKey: 'status_pending', status: ClaimStatus.pending),
    (labelKey: 'status_approved', status: ClaimStatus.approved),
    (labelKey: 'status_rejected', status: ClaimStatus.rejected),
  ];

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

  String _geofenceLabel(BuildContext context, FuelClaimModel claim) {
    return claim.locationVerified
        ? context.tr('geofence_match')
        : context.tr('unverified_location');
  }

  @override
  Widget build(BuildContext context) {
    // Subscribe to LanguageScope for instant EN/BM switching
    LanguageScope.of(context);
    final appState = AppStateScope.of(context);
    final user = appState.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('history_title')),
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
                ? context.tr('all_logged_claims')
                : context.tr(
                    'filtered_claims_title',
                    params: {'status': _statusLabel(context, _selectedStatus!)},
                  );

            final String recordsCountLabel = filteredClaims.length == 1
                ? context.tr(
                    'record_singular',
                    params: {'count': '${filteredClaims.length}'},
                  )
                : context.tr(
                    'record_plural',
                    params: {'count': '${filteredClaims.length}'},
                  );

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
                      context,
                      totalLiters,
                      totalSpend,
                      filteredClaims.length,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.mdCompact),

                  // Status Filter Chips: All, Pending, Approved, Rejected
                  _buildStatusFilterChips(context, allClaims),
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
                          recordsCountLabel,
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
                                  color: AppColors.brandRed,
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
                                  return _buildClaimItemCard(ctx, claim);
                                },
                              )
                            : _buildEmptyState(context),
                  ),

                  const SizedBox(height: AppDimensions.lg),

                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.screenMargin,
                    ),
                    child: _buildAuditNotice(context),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatsSummary(
    BuildContext context,
    double totalLiters,
    double totalSpend,
    int count,
  ) {
    final String claimCountLabel = count == 1
        ? context.tr('claim_singular', params: {'count': '$count'})
        : context.tr('claim_plural', params: {'count': '$count'});

    return ObpCard(
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('total_volume'),
                      style: AppTypography.labelSm,
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '${totalLiters.toStringAsFixed(1)} L',
                      style: AppTypography.headlineLg,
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
                      Text(
                        context.tr('subsidized_value'),
                        style: AppTypography.labelSm,
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        'RM ${totalSpend.toStringAsFixed(2)}',
                        style: AppTypography.headlineLg,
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
          const Divider(height: 1.0, color: AppColors.divider),
          const SizedBox(height: AppDimensions.mdCompact),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('skds_rate_label'),
                  style: AppTypography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              Text(
                claimCountLabel,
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

  Widget _buildStatusFilterChips(
    BuildContext context,
    List<FuelClaimModel> allClaims,
  ) {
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
                        BorderRadius.circular(AppDimensions.radiusSm),
                    color: isSelected
                        ? AppColors.brandRed
                        : AppColors.surfaceCard,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.brandRed
                          : AppColors.surfaceBorder,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusSm),
                    child: InkWell(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusSm),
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
                            '${ctx.tr(opt.labelKey)} ($count)',
                            style: AppTypography.labelSm.copyWith(
                              color: isSelected
                                  ? AppColors.onBrandRed
                                  : AppColors.textPrimary,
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

  Widget _buildEmptyState(BuildContext context) {
    final filterDesc = _selectedStatus == null
        ? context.tr('no_claims_all_desc')
        : context.tr(
            'no_claims_filter_desc',
            params: {
              'status': _statusLabel(context, _selectedStatus!).toLowerCase(),
            },
          );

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
              context.tr('no_claims_found_title'),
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
                label: Text(
                  context.tr('show_all_claims'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brandRedText,
                  side: const BorderSide(color: AppColors.outline),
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

  Widget _buildClaimItemCard(BuildContext context, FuelClaimModel claim) {
    return ObpCard(
      onTap: () => _showClaimDetailsDialog(context, claim),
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
                          : context.tr('shell_station_fallback'),
                      style: AppTypography.labelMd,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '${claim.plateNumber} · ${claim.formattedDate}',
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
                    ObpStatusBadge.anomaly(
                      label: context.tr('status_anomaly_flagged'),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.mdCompact),
          const Divider(height: 1.0, color: AppColors.divider),
          const SizedBox(height: AppDimensions.mdCompact),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('diesel_label'),
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '${claim.dieselLitres.toStringAsFixed(1)} L',
                      style: AppTypography.monoNumeric,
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
                    Text(
                      context.tr('odometer_label'),
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '${claim.ocrMileage} km',
                      style: AppTypography.monoNumeric,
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
                    Text(
                      context.tr('efficiency_label'),
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '${claim.kmPerLitre.toStringAsFixed(2)} km/L',
                      style: AppTypography.monoNumeric.copyWith(
                        color: (claim.kmPerLitre >= 2.0 &&
                                claim.kmPerLitre <= 8.0)
                            ? AppColors.statusSuccessText
                            : AppColors.statusWarningText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          if (claim.status == ClaimStatus.rejected &&
              claim.rejectionReason != null &&
              claim.rejectionReason!.trim().isNotEmpty) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8.0),
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 8.0,
              ),
              decoration: BoxDecoration(
                color: AppColors.statusErrorBg,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                border: Border.all(color: AppColors.statusErrorBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1.0),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: 15.0,
                      color: AppColors.statusError,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Expanded(
                    child: Text(
                      '${context.tr('rejection_reason_label')}: ${claim.rejectionReason!.trim()}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.statusErrorText,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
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
                  claim.isAnomaly && claim.anomalyReason.isNotEmpty
                      ? claim.anomalyReason
                      : context.tr(
                          'claim_meta_summary',
                          params: {
                            'geo': _geofenceLabel(context, claim),
                            'delta': '${claim.distanceTravelled}',
                            'ocr': claim.ocrConfidencePercent
                                .toStringAsFixed(0),
                          },
                        ),
                  style: AppTypography.caption.copyWith(
                    color: claim.isAnomaly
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

  void _showClaimDetailsDialog(BuildContext context, FuelClaimModel claim) {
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
                        ctx.tr('manager_rejection_reason'),
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.statusError,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        claim.rejectionReason!,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textPrimary,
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
                      ObpStatusBadge.anomaly(
                        label: ctx.tr('status_anomaly_flagged'),
                      ),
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

              Text(
                ctx.tr('detail_station', params: {'station': claim.stationName}),
                style: AppTypography.bodyMd,
              ),
              const SizedBox(height: 4.0),
              Text(
                ctx.tr(
                  'detail_geofence',
                  params: {'status': _geofenceLabel(ctx, claim)},
                ),
                style: AppTypography.bodySm.copyWith(
                  color: claim.locationVerified
                      ? AppColors.statusSuccessText
                      : AppColors.statusWarningText,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                ctx.tr('detail_submitted', params: {'date': claim.formattedDate}),
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: 4.0),
              Text(
                ctx.tr('detail_plate', params: {'plate': claim.plateNumber}),
                style: AppTypography.bodySm,
              ),
              const Divider(height: 22.0, color: AppColors.divider),

              _buildDetailRow(
                ctx.tr('detail_prev_odo'),
                '${claim.previousOdometer} km',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                ctx.tr('detail_scanned_odo'),
                '${claim.ocrMileage} km',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                ctx.tr('detail_dist_delta'),
                '+${claim.distanceTravelled} km',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                ctx.tr('detail_diesel_pumped'),
                '${claim.dieselLitres.toStringAsFixed(1)} L',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                ctx.tr('detail_fuel_eff'),
                '${claim.kmPerLitre.toStringAsFixed(2)} km/L',
              ),
              const SizedBox(height: 6.0),
              _buildDetailRow(
                ctx.tr('detail_ocr_conf'),
                '${claim.ocrConfidencePercent.toStringAsFixed(1)}%',
              ),
              if (claim.gpsLocation.isNotEmpty) ...[
                const SizedBox(height: 8.0),
                Text(
                  ctx.tr(
                    'detail_gps_address',
                    params: {
                      'address': claim.gpsLocation,
                      'lat': claim.latitude.toStringAsFixed(5),
                      'lng': claim.longitude.toStringAsFixed(5),
                    },
                  ),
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
            label: ctx.tr('close'),
            height: 48.0,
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

  Widget _buildAuditNotice(BuildContext context) {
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
              context.tr('history_sync_footer'),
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

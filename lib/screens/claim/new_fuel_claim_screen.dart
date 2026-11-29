import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_typography.dart';
import '../../core/state/app_state.dart';
import '../../models/quota_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/image_watermark_service.dart';
import '../../services/location_service.dart';
import '../../services/ocr_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/obp_button.dart';
import '../../widgets/obp_card.dart';
import '../../widgets/obp_status_badge.dart';

class NewFuelClaimScreen extends StatefulWidget {
  const NewFuelClaimScreen({super.key});

  @override
  State<NewFuelClaimScreen> createState() => _NewFuelClaimScreenState();
}

class _NewFuelClaimScreenState extends State<NewFuelClaimScreen> {
  final ImagePicker _picker = ImagePicker();

  // Step 1: Odometer OCR, Watermarking & Base64 Compression
  File? _odometerFile;
  final TextEditingController _odometerController = TextEditingController();
  bool _isScanningOdo = false;
  double _ocrConfidence = 0.0; // 0.0 - 1.0 from OcrService
  bool _odometerScanned = false;
  String _captureSource = 'live_camera';
  String? _imageHash;
  String? _receiptPhotoBase64;
  int _compressedSizeBytes = 0;

  // Step 2: Live GPS & Overpass 250m Shell Geofence Verification
  bool _isRefreshingGps = false;
  LocationVerificationResult? _locationResult;
  bool _locationVerified = false;
  String _stationName = 'Location Not Verified';
  double? _gpsLat;
  double? _gpsLng;
  String _gpsAddress =
      'Tap "Refresh GPS Location" to verify nearby Shell station';

  // Step 3: Pumped Diesel Litres
  final TextEditingController _litersController = TextEditingController();

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _verifyGpsLocation();
    });
  }

  @override
  void dispose() {
    _odometerController.dispose();
    _litersController.dispose();
    super.dispose();
  }

  Future<void> _captureOdometer(
    ImageSource source, {
    bool isDevTest = false,
  }) async {
    if (_isScanningOdo || _isRefreshingGps) return;

    // Strict security check: In release builds, only live camera is allowed
    if (!kDebugMode && source != ImageSource.camera) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Security Notice: Only live camera capture is permitted for odometer verification.',
          ),
          backgroundColor: AppColors.statusError,
        ),
      );
      return;
    }

    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1280,
      );

      if (picked == null) return;

      setState(() {
        _isScanningOdo = true;
        _captureSource = isDevTest ? 'dev_gallery_test' : 'live_camera';
      });

      final originalFile = File(picked.path);
      if (!mounted) return;
      final appState = AppStateScope.of(context);

      // 1. Compute SHA-256 `imageHash` on the captured photo bytes BEFORE watermarking
      final String preWatermarkHash =
          await ImageWatermarkService.computeSha256(originalFile);

      // Query `fuelClaims` where `imageHash == hash` to block duplicate image reuse
      final bool isDuplicate =
          await appState.checkIsDuplicateImageHash(preWatermarkHash);
      if (isDuplicate) {
        if (!mounted) return;
        setState(() {
          _isScanningOdo = false;
        });
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              side: const BorderSide(color: AppColors.statusErrorBorder),
            ),
            icon: const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.statusError,
              size: 40.0,
            ),
            title: const Text(
              'Duplicate Photo Rejected',
              style: AppTypography.headlineMd,
            ),
            content: const Text(
              'Anti-spoofing alert: This exact photo hash already exists in Firestore fuelClaims. Please capture a live photo of the current dashboard odometer.',
              style: AppTypography.bodyMd,
            ),
            actions: [
              ObpButton(
                label: 'Understood',
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        );
        return;
      }

      // 2. Extract odometer digits via Google ML Kit OCR with dynamic confidence
      final ocrResult = await OcrService.extractOdometerMileage(picked.path);

      // 3. Burn watermark bar, resize to max width 800px, and compress to JPEG Base64 data URI
      if (!mounted) return;
      final vehiclePlate = appState.assignedVehicle.plateNumber;

      final watermarkRes = await ImageWatermarkService.applyWatermark(
        originalImage: originalFile,
        plateNumber: vehiclePlate,
        latitude: _gpsLat,
        longitude: _gpsLng,
        timestamp: DateTime.now(),
      );

      if (!mounted) return;

      setState(() {
        _odometerFile = watermarkRes.watermarkedFile;
        _imageHash = watermarkRes.imageHash;
        _receiptPhotoBase64 = watermarkRes.base64DataUri;
        _compressedSizeBytes = watermarkRes.compressedSizeBytes;
        _ocrConfidence = ocrResult.confidence;
        _odometerScanned = true;

        if (ocrResult.isSuccess && ocrResult.mileageKm != null) {
          _odometerController.text = ocrResult.mileageKm.toString();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Photo watermarked & compressed. Please verify or enter the odometer digits below.',
              ),
            ),
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Camera capture error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isScanningOdo = false);
      }
    }
  }

  Future<void> _verifyGpsLocation() async {
    if (_isRefreshingGps || _isScanningOdo) return;

    setState(() => _isRefreshingGps = true);

    try {
      final res = await LocationService.getCurrentVerification();
      if (!mounted) return;

      setState(() {
        _locationResult = res;
        _stationName = res.stationName;
        _gpsLat = res.latitude;
        _gpsLng = res.longitude;
        _gpsAddress = res.address;
        _locationVerified = res.isInsideGeofence;
      });

      if (res.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.isInsideGeofence
                  ? 'Geofence Match: ${res.stationName} (${res.distanceMeters.toStringAsFixed(0)}m away)'
                  : 'Unverified GPS: Outside 250m Shell station perimeter (${res.address})',
            ),
            backgroundColor: res.isInsideGeofence
                ? AppColors.statusSuccess
                : AppColors.statusWarning,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.statusMessage ??
                  'GPS lock unavailable. Please check location permissions.',
            ),
            backgroundColor: AppColors.statusWarning,
          ),
        );
      }
    } catch (e) {
      debugPrint('[NewFuelClaimScreen] Error refreshing GPS: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('GPS verification error: $e'),
          backgroundColor: AppColors.statusError,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isRefreshingGps = false);
      }
    }
  }

  Future<void> _handleSubmit(VehicleModel liveVehicle) async {
    if (_receiptPhotoBase64 == null ||
        _receiptPhotoBase64!.isEmpty ||
        _imageHash == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please capture a live dashboard odometer photo before submitting.',
          ),
          backgroundColor: AppColors.statusWarning,
        ),
      );
      return;
    }

    final ocrMileage = int.tryParse(
      _odometerController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (ocrMileage == null || ocrMileage <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid odometer reading.')),
      );
      return;
    }

    final dieselLitres =
        double.tryParse(_litersController.text.trim()) ?? 0.0;
    if (dieselLitres <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid pumped diesel litres (> 0 L).'),
        ),
      );
      return;
    }

    // Validate diesel litres <= remaining vehicle quota
    if (liveVehicle.skdsQuotaLimit > 0 &&
        dieselLitres > liveVehicle.remainingQuota) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            side: const BorderSide(color: AppColors.statusErrorBorder),
          ),
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.statusError,
            size: 40.0,
          ),
          title: const Text(
            'Quota Limit Exceeded',
            style: AppTypography.headlineMd,
          ),
          content: Text(
            'Requested volume (${dieselLitres.toStringAsFixed(1)} L) exceeds your vehicle\'s remaining monthly SKDS quota of ${liveVehicle.remainingQuota.toStringAsFixed(1)} L.',
            style: AppTypography.bodyMd,
          ),
          actions: [
            ObpButton(
              label: 'Adjust Litres',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      );
      return;
    }

    final int previousOdometer = liveVehicle.lastOdometer;

    // Hard block submission if `ocrMileage <= vehicle.lastOdometer`
    if (ocrMileage <= previousOdometer) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            side: const BorderSide(color: AppColors.statusErrorBorder),
          ),
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.statusError,
            size: 40.0,
          ),
          title: const Text(
            'Invalid Odometer Reading',
            style: AppTypography.headlineMd,
          ),
          content: Text(
            'Odometer reading ($ocrMileage km) cannot be lower than or equal to the vehicle\'s last approved reading of $previousOdometer km.\n\nPlease scan or enter the true current dashboard reading.',
            style: AppTypography.bodyMd,
          ),
          actions: [
            ObpButton(
              label: 'Re-enter Reading',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      );
      return;
    }

    final appState = AppStateScope.of(context);

    // Double-check duplicate imageHash before write
    final isDuplicate =
        await appState.checkIsDuplicateImageHash(_imageHash!);
    if (!mounted) return;
    if (isDuplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Submission blocked: Duplicate odometer image hash already exists in Firestore.',
          ),
          backgroundColor: AppColors.statusError,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    // Compute sequential delta & efficiency
    final int distanceTravelled = ocrMileage - previousOdometer;
    final double kmPerLitre = distanceTravelled / dieselLitres;
    final double ocrConfidencePercent =
        (_ocrConfidence * 100.0).clamp(0.0, 100.0);
    final String geofenceStatus =
        _locationVerified ? 'Geofence Match' : 'Unverified';

    // Evaluate all 5 Anomaly Conditions
    final List<String> anomalyReasons = [];

    if (kmPerLitre < 2.0) {
      anomalyReasons.add(
        'Low fuel efficiency (${kmPerLitre.toStringAsFixed(2)} KM/L < 2.0 KM/L)',
      );
    } else if (kmPerLitre > 8.0) {
      anomalyReasons.add(
        'Abnormally high efficiency (${kmPerLitre.toStringAsFixed(2)} KM/L > 8.0 KM/L)',
      );
    }

    if (distanceTravelled > 1500) {
      anomalyReasons.add(
        'Distance travelled ($distanceTravelled km) exceeds 1,500 km single-refill threshold',
      );
    }

    if (ocrConfidencePercent < 80.0) {
      anomalyReasons.add(
        'Low OCR confidence (${ocrConfidencePercent.toStringAsFixed(1)}% < 80%)',
      );
    }

    if (geofenceStatus == 'Unverified') {
      anomalyReasons.add(
        'Unverified GPS location (outside 250m Shell station geofence)',
      );
    }

    final bool isAnomaly = anomalyReasons.isNotEmpty;
    final String anomalyReason =
        isAnomaly ? anomalyReasons.join(' • ') : '';

    setState(() => _isSubmitting = true);

    try {
      final createdClaim = await appState.submitNewClaim(
        stationName: _stationName,
        geofenceStatus: geofenceStatus,
        gpsLocation: _gpsAddress,
        latitude: _gpsLat ?? 0.0,
        longitude: _gpsLng ?? 0.0,
        dieselLitres: dieselLitres,
        ocrMileage: ocrMileage,
        previousOdometer: previousOdometer,
        distanceTravelled: distanceTravelled,
        kmPerLitre: kmPerLitre,
        ocrConfidencePercent: ocrConfidencePercent,
        receiptPhotoBase64: _receiptPhotoBase64!,
        imageHash: _imageHash!,
        captureSource: _captureSource,
        isAnomaly: isAnomaly,
        anomalyReason: anomalyReason,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            side: BorderSide(
              color: isAnomaly
                  ? AppColors.statusErrorBorder
                  : AppColors.surfaceBorder,
            ),
          ),
          icon: Container(
            width: 56.0,
            height: 56.0,
            decoration: BoxDecoration(
              color: isAnomaly
                  ? AppColors.statusErrorBg
                  : AppColors.statusSuccessBg,
              shape: BoxShape.circle,
              border: Border.all(
                color: isAnomaly
                    ? AppColors.statusErrorBorder
                    : AppColors.statusSuccessBorder,
              ),
            ),
            child: Icon(
              isAnomaly
                  ? Icons.warning_amber_rounded
                  : Icons.check_circle_rounded,
              color:
                  isAnomaly ? AppColors.statusError : AppColors.statusSuccess,
              size: 34.0,
            ),
          ),
          title: Text(
            isAnomaly
                ? 'Claim Logged (Anomaly Flagged)'
                : 'Claim Submitted to Firestore',
            style: AppTypography.headlineMd,
            textAlign: TextAlign.center,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Claim ${createdClaim.claimID} for ${dieselLitres.toStringAsFixed(1)} L ($ocrMileage KM, ${kmPerLitre.toStringAsFixed(2)} KM/L) has been stored directly in Cloud Firestore with Base64 watermarked proof.',
                style: AppTypography.bodyMd,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.sm),
              if (isAnomaly) ...[
                Container(
                  padding: const EdgeInsets.all(10.0),
                  decoration: BoxDecoration(
                    color: AppColors.statusErrorBg,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: AppColors.statusErrorBorder),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Anomaly Reasons Flagged:',
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.statusError,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        anomalyReason,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.statusError,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
              ],
              Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(color: AppColors.surfaceBorder),
                ),
                child: Text(
                  'Status: Pending • Manager Notified in obp-fleet-hub',
                  style: AppTypography.caption.copyWith(
                    color: isAnomaly
                        ? AppColors.statusWarning
                        : AppColors.statusSuccess,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          actions: [
            ObpButton(
              label: 'Return to Dashboard',
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit claim to Firestore: $e'),
          backgroundColor: AppColors.statusError,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final user = appState.user;

    final parsedLiters =
        double.tryParse(_litersController.text.trim()) ?? 0.0;
    final totalAmount = parsedLiters * QuotaModel.defaultSubsidizedRate;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('New Fuel Claim'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: AmbientGlassBackground(
        child: SafeArea(
          child: StreamBuilder<VehicleModel?>(
            stream: appState.vehicleService.watchAssignedVehicle(
              assignedVehicleID: user.assignedVehicleID,
              driverUid: user.userID,
              driverID: user.driverID,
            ),
            initialData: appState.assignedVehicle.vehicleID.isNotEmpty
                ? appState.assignedVehicle
                : null,
            builder: (context, vehicleSnap) {
              final vehicle = vehicleSnap.data ?? appState.assignedVehicle;

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenMargin,
                  vertical: AppDimensions.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Active Shift Context Bar
                    _buildContextBar(vehicle),
                    const SizedBox(height: AppDimensions.mdCompact),

                    // Step 1: Odometer OCR & Base64 Watermark Bento Card
                    _buildOdometerStep(vehicle),
                    const SizedBox(height: AppDimensions.mdCompact),

                    // Step 2: GPS Verification Bento Card
                    _buildGpsStep(),
                    const SizedBox(height: AppDimensions.mdCompact),

                    // Step 3: Diesel Volume Input Bento Card
                    _buildDieselVolumeStep(vehicle),
                    const SizedBox(height: AppDimensions.md),

                    // Total Calculation & Efficiency Preview Card
                    _buildSummaryCard(
                      vehicle: vehicle,
                      liters: parsedLiters,
                      totalAmount: totalAmount,
                    ),
                    const SizedBox(height: AppDimensions.lg),

                    // Primary Submit Button (52px height, single-line ellipsis safe)
                    ObpButton(
                      label: 'Submit Claim to Manager',
                      icon: Icons.cloud_upload_rounded,
                      height: AppDimensions.buttonHeight,
                      isLoading: _isSubmitting,
                      onPressed: (_isSubmitting ||
                              _isRefreshingGps ||
                              _isScanningOdo)
                          ? null
                          : () => _handleSubmit(vehicle),
                    ),
                    const SizedBox(height: AppDimensions.md),
                    _buildLegalDisclaimer(),
                    const SizedBox(height: AppDimensions.xl),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContextBar(VehicleModel vehicle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.surfaceBorder, width: 1.0),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  size: 16.0,
                  color: AppColors.crimsonStart,
                ),
                const SizedBox(width: 6.0),
                Flexible(
                  child: Text(
                    'Lorry: ${vehicle.plateNumber.isNotEmpty ? vehicle.plateNumber : "Unassigned"}',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          Text(
            'Quota Left: ${vehicle.remainingQuota.toStringAsFixed(1)} L',
            style: AppTypography.labelSm.copyWith(
              color: AppColors.statusSuccess,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOdometerStep(VehicleModel vehicle) {
    final bool hasScannedPhoto = _odometerScanned && _odometerFile != null;
    final double confidencePct = (_ocrConfidence * 100.0).clamp(0.0, 100.0);

    return ObpCard(
      accentColor:
          hasScannedPhoto ? AppColors.statusSuccess : AppColors.surfaceBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  '1. Scan Dashboard Odometer',
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              if (_isScanningOdo)
                const SizedBox(
                  width: 16.0,
                  height: 16.0,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                    color: AppColors.crimsonStart,
                  ),
                )
              else if (hasScannedPhoto)
                confidencePct >= 80.0
                    ? ObpStatusBadge.verified(
                        label: '${confidencePct.toStringAsFixed(1)}% OCR',
                      )
                    : ObpStatusBadge.warning(
                        label: '${confidencePct.toStringAsFixed(1)}% OCR',
                      )
              else
                ObpStatusBadge.warning(label: 'Pending Scan'),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            'Live camera capture required. Watermarked JPEG is compressed to Base64 for Firestore.',
            style: AppTypography.bodySm.copyWith(fontSize: 12.0),
          ),
          const SizedBox(height: AppDimensions.md),

          Container(
            padding: const EdgeInsets.all(AppDimensions.md),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.30),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(
                color: hasScannedPhoto
                    ? AppColors.statusSuccessBorder
                    : AppColors.surfaceBorder,
                width: 1.0,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    if (_odometerFile != null)
                      ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusSm),
                        child: Image.file(
                          _odometerFile!,
                          width: 52.0,
                          height: 52.0,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Container(
                        width: 52.0,
                        height: 52.0,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusSm),
                          border: Border.all(color: AppColors.surfaceBorder),
                        ),
                        child: const Icon(
                          Icons.camera_alt_outlined,
                          color: AppColors.crimsonStart,
                        ),
                      ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Current Odometer Reading (KM)',
                            style: AppTypography.caption,
                          ),
                          TextFormField(
                            controller: _odometerController,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            style: AppTypography.headlineMd.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: false,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 4.0),
                              hintText: vehicle.lastOdometer > 0
                                  ? '> ${vehicle.lastOdometer} KM'
                                  : 'Scan or enter KM',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.mdCompact),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(
                          Icons.photo_camera_rounded,
                          size: 16.0,
                        ),
                        label: const Text(
                          'Live Camera',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AppDimensions.buttonHeightCompact,
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.06),
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.surfaceBorder),
                        ),
                        onPressed: (_isScanningOdo || _isRefreshingGps)
                            ? null
                            : () => _captureOdometer(ImageSource.camera),
                      ),
                    ),
                    if (kDebugMode) ...[
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.developer_mode, size: 15.0),
                          label: const Text(
                            'Dev: Test Image',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(
                              AppDimensions.buttonHeightCompact,
                            ),
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.06),
                            foregroundColor: AppColors.crimsonStart,
                            side: const BorderSide(
                              color: AppColors.surfaceBorder,
                            ),
                          ),
                          onPressed: (_isScanningOdo || _isRefreshingGps)
                              ? null
                              : () => _captureOdometer(
                                    ImageSource.gallery,
                                    isDevTest: true,
                                  ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8.0),
                Row(
                  children: [
                    const Icon(
                      Icons.history_rounded,
                      size: 13.0,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4.0),
                    Expanded(
                      child: Text(
                        'Last approved baseline: ${vehicle.lastOdometer} km',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (_imageHash != null) ...[
                  const SizedBox(height: 4.0),
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_user_rounded,
                        size: 13.0,
                        color: AppColors.statusSuccess,
                      ),
                      const SizedBox(width: 4.0),
                      Expanded(
                        child: Text(
                          'SHA-256: ${_imageHash!.substring(0, 12)}... • JPEG ${(_compressedSizeBytes / 1024).toStringAsFixed(0)} KB',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.statusSuccess,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGpsStep() {
    return ObpCard(
      accentColor:
          _locationVerified ? AppColors.statusSuccess : AppColors.surfaceBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  '2. Verify Petrol Station Location',
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              if (_isRefreshingGps)
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14.0,
                      height: 14.0,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        color: AppColors.crimsonStart,
                      ),
                    ),
                    SizedBox(width: 6.0),
                    Text('Acquiring...', style: AppTypography.caption),
                  ],
                )
              else if (_locationVerified)
                ObpStatusBadge.verified(label: 'Geofence Match')
              else
                ObpStatusBadge.warning(label: 'Unverified'),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            'Live GPS check verified against nearby Shell petrol stations (250m Overpass radius)',
            style: AppTypography.bodySm.copyWith(fontSize: 12.0),
          ),
          const SizedBox(height: AppDimensions.md),

          Container(
            padding: const EdgeInsets.all(AppDimensions.md),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.30),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(
                color: _locationVerified
                    ? AppColors.statusSuccessBorder
                    : AppColors.surfaceBorder,
                width: 1.0,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48.0,
                      height: 48.0,
                      decoration: BoxDecoration(
                        color: _locationVerified
                            ? AppColors.statusSuccessBg
                            : Colors.white.withValues(alpha: 0.06),
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusSm),
                        border: Border.all(
                          color: _locationVerified
                              ? AppColors.statusSuccessBorder
                              : AppColors.surfaceBorder,
                        ),
                      ),
                      child: Icon(
                        Icons.location_on_rounded,
                        color: _locationVerified
                            ? AppColors.statusSuccess
                            : AppColors.statusWarning,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _stationName,
                            style: AppTypography.labelMd,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2.0),
                          if (_gpsLat != null &&
                              _gpsLng != null &&
                              (_gpsLat != 0.0 || _gpsLng != 0.0))
                            Text(
                              '${_gpsLat!.toStringAsFixed(5)}° N, ${_gpsLng!.toStringAsFixed(5)}° E${_locationVerified && _locationResult != null ? ' • ${_locationResult!.distanceMeters.toStringAsFixed(0)}m' : ''}',
                              style: AppTypography.monoNumeric.copyWith(
                                fontSize: 11.5,
                                color: _locationVerified
                                    ? AppColors.statusSuccess
                                    : AppColors.statusWarning,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          else
                            Text(
                              'GPS fix not yet acquired',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          const SizedBox(height: 2.0),
                          Text(
                            _gpsAddress,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.mdCompact),
                SizedBox(
                  width: double.infinity,
                  height: AppDimensions.buttonHeightCompact,
                  child: OutlinedButton.icon(
                    icon: _isRefreshingGps
                        ? const SizedBox(
                            width: 15.0,
                            height: 15.0,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.0,
                              color: AppColors.crimsonStart,
                            ),
                          )
                        : const Icon(Icons.my_location_rounded, size: 16.0),
                    label: Text(
                      _isRefreshingGps
                          ? 'Scanning Nearby Stations...'
                          : 'Refresh GPS Location',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        AppDimensions.buttonHeightCompact,
                      ),
                      backgroundColor: Colors.white.withValues(alpha: 0.06),
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.surfaceBorder),
                    ),
                    onPressed: (_isRefreshingGps || _isScanningOdo)
                        ? null
                        : _verifyGpsLocation,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDieselVolumeStep(VehicleModel vehicle) {
    final enteredLitres =
        double.tryParse(_litersController.text.trim()) ?? 0.0;
    final bool isValidVolume = enteredLitres > 0 &&
        (vehicle.skdsQuotaLimit <= 0 ||
            enteredLitres <= vehicle.remainingQuota);

    return ObpCard(
      accentColor:
          isValidVolume ? AppColors.statusSuccess : AppColors.surfaceBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  '3. Enter Pumped Diesel Volume',
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              if (isValidVolume)
                ObpStatusBadge.verified(
                  label: '${enteredLitres.toStringAsFixed(1)} L',
                )
              else
                ObpStatusBadge.warning(label: 'Required'),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            'Enter the exact diesel volume in litres dispensed at the Shell pump (max ${vehicle.remainingQuota.toStringAsFixed(1)} L)',
            style: AppTypography.bodySm.copyWith(fontSize: 12.0),
          ),
          const SizedBox(height: AppDimensions.md),

          Container(
            padding: const EdgeInsets.all(AppDimensions.md),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.30),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(
                color: isValidVolume
                    ? AppColors.statusSuccessBorder
                    : AppColors.surfaceBorder,
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48.0,
                  height: 48.0,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                    border: Border.all(color: AppColors.surfaceBorder),
                  ),
                  child: const Icon(
                    Icons.local_gas_station_rounded,
                    color: AppColors.crimsonStart,
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pumped Diesel Volume (Litres)',
                        style: AppTypography.caption,
                      ),
                      TextFormField(
                        controller: _litersController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: AppTypography.headlineMd.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          filled: false,
                          contentPadding: EdgeInsets.symmetric(vertical: 4.0),
                          hintText: 'e.g. 150.0',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required VehicleModel vehicle,
    required double liters,
    required double totalAmount,
  }) {
    final int? enteredOdo = int.tryParse(
      _odometerController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    final int deltaKm = (enteredOdo != null && enteredOdo > vehicle.lastOdometer)
        ? (enteredOdo - vehicle.lastOdometer)
        : 0;
    final double kmPerLitre =
        (deltaKm > 0 && liters > 0) ? (deltaKm / liters) : 0.0;

    return ObpCard(
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text('Distance Delta:', style: AppTypography.bodySm),
              ),
              const SizedBox(width: 8.0),
              Text(
                deltaKm > 0 ? '+$deltaKm KM' : '-- KM',
                style: AppTypography.monoNumeric.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Computed Fuel Efficiency:',
                  style: AppTypography.bodySm,
                ),
              ),
              const SizedBox(width: 8.0),
              Text(
                kmPerLitre > 0
                    ? '${kmPerLitre.toStringAsFixed(2)} KM/L'
                    : '-- KM/L',
                style: AppTypography.monoNumeric.copyWith(
                  color: (kmPerLitre >= 2.0 && kmPerLitre <= 8.0)
                      ? AppColors.statusSuccess
                      : (kmPerLitre > 0
                          ? AppColors.statusWarning
                          : AppColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Subsidized Rate (SKDS 2.0):',
                  style: AppTypography.bodySm,
                ),
              ),
              const SizedBox(width: 8.0),
              Text(
                'RM ${QuotaModel.defaultSubsidizedRate.toStringAsFixed(2)} / Liter',
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.statusSuccess,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10.0),
            child: Divider(color: AppColors.divider),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Estimated Subsidy Value:',
                  style: AppTypography.labelMd,
                ),
              ),
              const SizedBox(width: 8.0),
              Text(
                'RM ${totalAmount.toStringAsFixed(2)}',
                style: AppTypography.headlineMd.copyWith(
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegalDisclaimer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 14.0,
            color: AppColors.textHint,
          ),
          const SizedBox(width: 6.0),
          Expanded(
            child: Text(
              'Watermarked photos are compressed to Base64 JPEG and stored directly in Cloud Firestore (fuelClaims) for Manager Audit on obp-fleet-hub.',
              style: AppTypography.caption.copyWith(color: AppColors.textHint),
            ),
          ),
        ],
      ),
    );
  }
}

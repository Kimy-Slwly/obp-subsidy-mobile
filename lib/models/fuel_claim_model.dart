import 'package:cloud_firestore/cloud_firestore.dart';

enum ClaimStatus {
  approved('Approved'),
  pending('Pending'),
  rejected('Rejected');

  final String label;
  const ClaimStatus(this.label);

  static ClaimStatus fromString(String? val) {
    switch (val?.trim().toLowerCase()) {
      case 'approved':
        return ClaimStatus.approved;
      case 'rejected':
        return ClaimStatus.rejected;
      default:
        return ClaimStatus.pending;
    }
  }
}

/// Firestore `fuelClaims` document model:
/// Fields: claimID, driverID, driverName, vehicleID, plateNumber, managerID,
/// dateSubmitted, gpsLocation, latitude, longitude, stationName, geofenceStatus,
/// ocrMileage, previousOdometer, distanceTravelled, dieselLitres, kmPerLitre,
/// ocrConfidence, receiptPhoto, imageHash, captureSource, isAnomaly, anomalyReason,
/// status ("Pending" | "Approved" | "Rejected"), rejectionReason, reviewedAt
class FuelClaimModel {
  final String claimID;
  final String driverID;
  final String driverName;
  final String vehicleID;
  final String plateNumber;
  final String managerID;
  final DateTime dateSubmitted;
  final String gpsLocation;
  final double latitude;
  final double longitude;
  final String stationName;
  final String geofenceStatus;
  final int ocrMileage;
  final int previousOdometer;
  final int distanceTravelled;
  final double dieselLitres;
  final double kmPerLitre;
  final double ocrConfidence; // Stored as percentage 0.0 - 100.0
  final String receiptPhoto; // Base64 data URI: "data:image/jpeg;base64,..."
  final String imageHash;
  final String captureSource;
  final bool isAnomaly;
  final String anomalyReason;
  final ClaimStatus status;
  final String? rejectionReason;
  final DateTime? reviewedAt;

  static const double defaultSubsidizedRate = 2.15;

  const FuelClaimModel({
    required this.claimID,
    required this.driverID,
    required this.driverName,
    required this.vehicleID,
    required this.plateNumber,
    required this.managerID,
    required this.dateSubmitted,
    required this.gpsLocation,
    required this.latitude,
    required this.longitude,
    required this.stationName,
    required this.geofenceStatus,
    required this.ocrMileage,
    required this.previousOdometer,
    required this.distanceTravelled,
    required this.dieselLitres,
    required this.kmPerLitre,
    required this.ocrConfidence,
    required this.receiptPhoto,
    required this.imageHash,
    this.captureSource = 'live_camera',
    this.isAnomaly = false,
    this.anomalyReason = '',
    this.status = ClaimStatus.pending,
    this.rejectionReason,
    this.reviewedAt,
  });

  // Compatibility getters used across UI cards
  String get id => claimID;
  String get claimId => claimID;
  String get driverId => driverID;
  String get vehicleId => vehicleID;
  String get vehiclePlate => plateNumber;
  double get liters => dieselLitres;
  double get ratePerLiter => defaultSubsidizedRate;
  double get totalAmount => dieselLitres * defaultSubsidizedRate;
  int get odometerKm => ocrMileage;
  DateTime get createdAt => dateSubmitted;
  String? get gpsAddress => gpsLocation.isNotEmpty ? gpsLocation : null;
  double? get gpsLatitude => latitude;
  double? get gpsLongitude => longitude;
  bool get locationVerified =>
      geofenceStatus.toLowerCase().contains('match') ||
      geofenceStatus.toLowerCase() == 'verified';
  String? get managerFeedback =>
      (rejectionReason != null && rejectionReason!.trim().isNotEmpty)
          ? rejectionReason
          : null;

  /// Normalized confidence percentage (0.0 to 100.0)
  double get ocrConfidencePercent =>
      ocrConfidence <= 1.0 && ocrConfidence > 0.0
          ? ocrConfidence * 100.0
          : ocrConfidence;

  String get formattedDate {
    final day = dateSubmitted.day.toString().padLeft(2, '0');
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = monthNames[dateSubmitted.month - 1];
    final year = dateSubmitted.year;
    final hour = dateSubmitted.hour.toString().padLeft(2, '0');
    final minute = dateSubmitted.minute.toString().padLeft(2, '0');
    return '$day $month $year • $hour:$minute';
  }

  static DateTime _parseDateTime(dynamic raw) {
    if (raw == null) return DateTime.now();
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
    try {
      return (raw as dynamic).toDate() as DateTime;
    } catch (_) {
      return DateTime.now();
    }
  }

  static DateTime? _parseNullableDateTime(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    try {
      return (raw as dynamic).toDate() as DateTime;
    } catch (_) {
      return null;
    }
  }

  factory FuelClaimModel.fromMap(String docId, Map<String, dynamic> data) {
    final rawConfidence = (data['ocrConfidence'] as num?)?.toDouble() ?? 0.0;
    final normalizedConfidence =
        (rawConfidence <= 1.0 && rawConfidence > 0.0)
            ? rawConfidence * 100.0
            : rawConfidence;

    final resolvedClaimId = (data['claimID'] as String?)?.trim() ??
        (data['claimId'] as String?)?.trim();

    final rawGpsLocation = data['gpsLocation'];
    String gpsLocString = '';
    if (rawGpsLocation is String) {
      gpsLocString = rawGpsLocation;
    } else if (rawGpsLocation is GeoPoint) {
      gpsLocString =
          '${rawGpsLocation.latitude.toStringAsFixed(5)}, ${rawGpsLocation.longitude.toStringAsFixed(5)}';
    } else if (data['gpsAddress'] is String) {
      gpsLocString = data['gpsAddress'] as String;
    }

    return FuelClaimModel(
      claimID: (resolvedClaimId != null && resolvedClaimId.isNotEmpty)
          ? resolvedClaimId
          : docId,
      driverID: (data['driverID'] as String?)?.trim() ??
          (data['driverId'] as String?)?.trim() ??
          '',
      driverName: (data['driverName'] as String?)?.trim() ?? '',
      vehicleID: (data['vehicleID'] as String?)?.trim() ??
          (data['vehicleId'] as String?)?.trim() ??
          '',
      plateNumber: (data['plateNumber'] as String?)?.trim() ??
          (data['vehiclePlate'] as String?)?.trim() ??
          '',
      managerID: (data['managerID'] as String?)?.trim() ?? '',
      dateSubmitted: _parseDateTime(data['dateSubmitted'] ?? data['createdAt']),
      gpsLocation: gpsLocString,
      latitude: (data['latitude'] as num?)?.toDouble() ??
          (data['gpsLatitude'] as num?)?.toDouble() ??
          0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ??
          (data['gpsLongitude'] as num?)?.toDouble() ??
          0.0,
      stationName: (data['stationName'] as String?)?.trim() ?? '',
      geofenceStatus: (data['geofenceStatus'] as String?)?.trim() ?? 'Unverified',
      ocrMileage: (data['ocrMileage'] as num?)?.toInt() ??
          (data['odometerKm'] as num?)?.toInt() ??
          0,
      previousOdometer: (data['previousOdometer'] as num?)?.toInt() ?? 0,
      distanceTravelled: (data['distanceTravelled'] as num?)?.toInt() ?? 0,
      dieselLitres: (data['dieselLitres'] as num?)?.toDouble() ??
          (data['liters'] as num?)?.toDouble() ??
          0.0,
      kmPerLitre: (data['kmPerLitre'] as num?)?.toDouble() ?? 0.0,
      ocrConfidence: normalizedConfidence,
      receiptPhoto: (data['receiptPhoto'] as String?)?.trim() ??
          (data['odometerImageUrl'] as String?)?.trim() ??
          '',
      imageHash: (data['imageHash'] as String?)?.trim() ?? '',
      captureSource: (data['captureSource'] as String?)?.trim() ?? 'live_camera',
      isAnomaly: data['isAnomaly'] as bool? ?? false,
      anomalyReason: (data['anomalyReason'] as String?)?.trim() ?? '',
      status: ClaimStatus.fromString(data['status'] as String?),
      rejectionReason: (data['rejectionReason'] as String?)?.trim(),
      reviewedAt: _parseNullableDateTime(data['reviewedAt']),
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'claimID': claimID,
      'driverID': driverID,
      'driverName': driverName,
      'vehicleID': vehicleID,
      'plateNumber': plateNumber,
      'managerID': managerID,
      'dateSubmitted': FieldValue.serverTimestamp(),
      'gpsLocation': gpsLocation,
      'latitude': latitude,
      'longitude': longitude,
      'stationName': stationName,
      'geofenceStatus': geofenceStatus,
      'ocrMileage': ocrMileage,
      'previousOdometer': previousOdometer,
      'distanceTravelled': distanceTravelled,
      'dieselLitres': dieselLitres,
      'kmPerLitre': kmPerLitre,
      'ocrConfidence': ocrConfidencePercent,
      'receiptPhoto': receiptPhoto,
      'imageHash': imageHash,
      'captureSource': captureSource,
      'isAnomaly': isAnomaly,
      'anomalyReason': anomalyReason,
      'status': status.label, // "Pending" | "Approved" | "Rejected"
      'rejectionReason': rejectionReason ?? '',
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
    };
  }
}

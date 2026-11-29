import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/fuel_claim_model.dart';
import 'firebase_service.dart';

class FuelClaimService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Real-time stream of `fuelClaims` filtered by `driverID == uid` (or matching user's `driverID`),
  /// ordered by `dateSubmitted` descending.
  Stream<List<FuelClaimModel>> watchDriverClaims({
    required String uid,
    String? driverID,
    int? limit,
  }) {
    if (!FirebaseService.isInitialized || uid.trim().isEmpty) {
      return Stream.value(const <FuelClaimModel>[]);
    }

    final keys = <String>{
      uid.trim(),
      if (driverID != null && driverID.trim().isNotEmpty) driverID.trim(),
    }.toList();

    final Query<Map<String, dynamic>> query = keys.length == 1
        ? _firestore
            .collection('fuelClaims')
            .where('driverID', isEqualTo: keys.first)
        : _firestore
            .collection('fuelClaims')
            .where('driverID', whereIn: keys);

    return query.snapshots().map<List<FuelClaimModel>>((snapshot) {
      final list = snapshot.docs
          .map<FuelClaimModel>(
            (doc) => FuelClaimModel.fromMap(doc.id, doc.data()),
          )
          .toList();

      // Sort newest first by dateSubmitted descending
      list.sort((a, b) => b.dateSubmitted.compareTo(a.dateSubmitted));

      if (limit != null && list.length > limit) {
        return list.take(limit).toList();
      }
      return list;
    }).handleError((error) {
      debugPrint('[FuelClaimService] Error streaming fuelClaims: $error');
    });
  }

  /// Checks `fuelClaims` where `imageHash == hash` to block duplicate image reuse.
  Future<bool> checkIsDuplicateImageHash(String imageHash) async {
    if (!FirebaseService.isInitialized || imageHash.trim().isEmpty) {
      return false;
    }

    try {
      final query = await _firestore
          .collection('fuelClaims')
          .where('imageHash', isEqualTo: imageHash.trim())
          .limit(1)
          .get();

      return query.docs.isNotEmpty;
    } catch (e) {
      debugPrint('[FuelClaimService] Error checking duplicate image hash: $e');
      return false;
    }
  }

  /// Writes a new claim directly to `fuelClaims/{claimID}` with `receiptPhoto` storing
  /// the compressed `"data:image/jpeg;base64,..."` string, `status: "Pending"`, and
  /// `dateSubmitted: FieldValue.serverTimestamp()`, and writes a notification document
  /// in `notifications` for the vehicle's `managerID`.
  Future<FuelClaimModel> submitClaim({
    required String driverID,
    required String driverName,
    required String vehicleID,
    required String plateNumber,
    required String managerID,
    required String gpsLocation,
    required double latitude,
    required double longitude,
    required String stationName,
    required String geofenceStatus,
    required int ocrMileage,
    required int previousOdometer,
    required int distanceTravelled,
    required double dieselLitres,
    required double kmPerLitre,
    required double ocrConfidencePercent,
    required String receiptPhotoBase64,
    required String imageHash,
    required String captureSource,
    required bool isAnomaly,
    required String anomalyReason,
  }) async {
    final docRef = _firestore.collection('fuelClaims').doc();
    final String claimID = docRef.id;

    final claim = FuelClaimModel(
      claimID: claimID,
      driverID: driverID,
      driverName: driverName,
      vehicleID: vehicleID,
      plateNumber: plateNumber,
      managerID: managerID,
      dateSubmitted: DateTime.now(),
      gpsLocation: gpsLocation,
      latitude: latitude,
      longitude: longitude,
      stationName: stationName,
      geofenceStatus: geofenceStatus,
      ocrMileage: ocrMileage,
      previousOdometer: previousOdometer,
      distanceTravelled: distanceTravelled,
      dieselLitres: dieselLitres,
      kmPerLitre: kmPerLitre,
      ocrConfidence: ocrConfidencePercent,
      receiptPhoto: receiptPhotoBase64,
      imageHash: imageHash,
      captureSource: captureSource,
      isAnomaly: isAnomaly,
      anomalyReason: anomalyReason,
      status: ClaimStatus.pending,
      rejectionReason: '',
      reviewedAt: null,
    );

    // 1. Write complete document directly to `fuelClaims/{claimID}`
    await docRef.set(claim.toFirestoreMap());

    // 2. Write a notification document in `notifications` for the vehicle's `managerID`
    final notifRef = _firestore.collection('notifications').doc();
    final String targetManagerId =
        managerID.trim().isNotEmpty ? managerID.trim() : driverID;
    final String notifMessage = isAnomaly
        ? 'Anomaly alert on fuel claim for $plateNumber (${dieselLitres.toStringAsFixed(1)} L at $stationName): $anomalyReason'
        : 'New fuel claim submitted for $plateNumber (${dieselLitres.toStringAsFixed(1)} L at $stationName, $ocrMileage KM).';

    await notifRef.set({
      'notificationID': notifRef.id,
      'userID': targetManagerId,
      'claimID': claimID,
      'message': notifMessage,
      'type': isAnomaly ? 'anomaly_alert' : 'new_claim',
      'dateSent': FieldValue.serverTimestamp(),
      'isRead': false,
    });

    debugPrint(
      '[FuelClaimService] Saved fuelClaims/$claimID & notification/${notifRef.id} for manager $targetManagerId',
    );

    return claim;
  }
}

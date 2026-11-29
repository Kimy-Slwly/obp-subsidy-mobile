import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/quota_model.dart';
import '../models/vehicle_model.dart';
import 'firebase_service.dart';

class FleetPoolSummary {
  final double totalUsedLitres;
  final double totalPoolLitres;
  final int vehicleCount;

  const FleetPoolSummary({
    required this.totalUsedLitres,
    this.totalPoolLitres = QuotaModel.fleetMonthlyPoolLimit,
    required this.vehicleCount,
  });

  double get remainingPoolLitres =>
      (totalPoolLitres - totalUsedLitres).clamp(0.0, totalPoolLitres);

  double get poolUsageRatio =>
      totalPoolLitres > 0 ? (totalUsedLitres / totalPoolLitres).clamp(0.0, 1.0) : 0.0;
}

class VehicleService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Real-time stream of `vehicles/{assignedVehicleID}` with automatic fallback
  /// lookup by `vehicleID` or `driverID` field if doc ID differs.
  Stream<VehicleModel?> watchAssignedVehicle({
    required String assignedVehicleID,
    String? driverUid,
    String? driverID,
  }) {
    if (!FirebaseService.isInitialized) {
      return Stream.value(null);
    }

    final cleanVehicleId = assignedVehicleID.trim();
    if (cleanVehicleId.isNotEmpty) {
      return _firestore
          .collection('vehicles')
          .doc(cleanVehicleId)
          .snapshots()
          .asyncMap((snapshot) async {
        if (snapshot.exists && snapshot.data() != null) {
          return VehicleModel.fromMap(snapshot.id, snapshot.data()!);
        }

        // Fallback query by `vehicleID == assignedVehicleID`
        final byField = await _firestore
            .collection('vehicles')
            .where('vehicleID', isEqualTo: cleanVehicleId)
            .limit(1)
            .get();
        if (byField.docs.isNotEmpty) {
          final doc = byField.docs.first;
          return VehicleModel.fromMap(doc.id, doc.data());
        }

        return _findVehicleByDriver(driverUid: driverUid, driverID: driverID);
      }).handleError((error) {
        debugPrint('[VehicleService] Error streaming vehicle $cleanVehicleId: $error');
      });
    }

    // If assignedVehicleID is empty on user doc, stream by driverID
    final keys = <String>{
      if (driverUid != null && driverUid.trim().isNotEmpty) driverUid.trim(),
      if (driverID != null && driverID.trim().isNotEmpty) driverID.trim(),
    }.toList();

    if (keys.isEmpty) {
      return Stream.value(null);
    }

    return _firestore
        .collection('vehicles')
        .where('driverID', whereIn: keys)
        .limit(1)
        .snapshots()
        .map<VehicleModel?>((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final doc = snapshot.docs.first;
        return VehicleModel.fromMap(doc.id, doc.data());
      }
      return null;
    }).handleError((error) {
      debugPrint('[VehicleService] Error streaming vehicle by driverID: $error');
    });
  }

  Future<VehicleModel?> _findVehicleByDriver({
    String? driverUid,
    String? driverID,
  }) async {
    final keys = <String>{
      if (driverUid != null && driverUid.trim().isNotEmpty) driverUid.trim(),
      if (driverID != null && driverID.trim().isNotEmpty) driverID.trim(),
    }.toList();
    if (keys.isEmpty) return null;

    try {
      final query = await _firestore
          .collection('vehicles')
          .where('driverID', whereIn: keys)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        return VehicleModel.fromMap(doc.id, doc.data());
      }
    } catch (e) {
      debugPrint('[VehicleService] Fallback driver vehicle query error: $e');
    }
    return null;
  }

  /// Real-time Fleet-wide SKDS Pool Summary:
  /// Sums `currentQuotaUsage` across all `vehicles` documents against the 5,400 L monthly pool.
  Stream<FleetPoolSummary> watchFleetPoolSummary() {
    if (!FirebaseService.isInitialized) {
      return Stream.value(
        const FleetPoolSummary(totalUsedLitres: 0.0, vehicleCount: 0),
      );
    }

    return _firestore
        .collection('vehicles')
        .snapshots()
        .map<FleetPoolSummary>((snapshot) {
      double totalUsed = 0.0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final usage = (data['currentQuotaUsage'] as num?)?.toDouble() ?? 0.0;
        totalUsed += usage;
      }
      return FleetPoolSummary(
        totalUsedLitres: totalUsed,
        totalPoolLitres: QuotaModel.fleetMonthlyPoolLimit,
        vehicleCount: snapshot.docs.length,
      );
    }).handleError((error) {
      debugPrint('[VehicleService] Error streaming fleet pool summary: $error');
    });
  }
}

/// Firestore `vehicles` document model:
/// Fields: vehicleID, plateNumber, model, driverID, managerID, skdsQuotaLimit, currentQuotaUsage, lastOdometer, status
class VehicleModel {
  final String vehicleID;
  final String plateNumber;
  final String model;
  final String driverID;
  final String managerID;
  final double skdsQuotaLimit;
  final double currentQuotaUsage;
  final int lastOdometer;
  final String status;

  const VehicleModel({
    required this.vehicleID,
    required this.plateNumber,
    required this.model,
    required this.driverID,
    required this.managerID,
    required this.skdsQuotaLimit,
    required this.currentQuotaUsage,
    required this.lastOdometer,
    required this.status,
  });

  // Compatibility getters
  String get id => vehicleID;
  double get monthlyQuotaLimit => skdsQuotaLimit;
  int get currentOdometer => lastOdometer;
  String get depot => 'Ong Brothers Petroleum Fleet';

  double get remainingQuota =>
      (skdsQuotaLimit - currentQuotaUsage).clamp(0.0, skdsQuotaLimit > 0 ? skdsQuotaLimit : double.infinity);

  double get usagePercentage =>
      skdsQuotaLimit > 0 ? (currentQuotaUsage / skdsQuotaLimit).clamp(0.0, 1.0) : 0.0;

  double get remainingPercentage =>
      skdsQuotaLimit > 0 ? (remainingQuota / skdsQuotaLimit).clamp(0.0, 1.0) : 0.0;

  bool get isActive => status.toLowerCase() == 'active';
  bool get isMaintenance => status.toLowerCase() == 'maintenance';

  factory VehicleModel.fromMap(String docId, Map<String, dynamic> data) {
    final resolvedId = (data['vehicleID'] as String?)?.trim();
    return VehicleModel(
      vehicleID: (resolvedId != null && resolvedId.isNotEmpty) ? resolvedId : docId,
      plateNumber: (data['plateNumber'] as String?)?.trim() ?? '',
      model: (data['model'] as String?)?.trim() ?? '',
      driverID: (data['driverID'] as String?)?.trim() ??
          (data['assignedDriverId'] as String?)?.trim() ??
          '',
      managerID: (data['managerID'] as String?)?.trim() ?? '',
      skdsQuotaLimit: (data['skdsQuotaLimit'] as num?)?.toDouble() ??
          (data['monthlyQuotaLimit'] as num?)?.toDouble() ??
          0.0,
      currentQuotaUsage: (data['currentQuotaUsage'] as num?)?.toDouble() ?? 0.0,
      lastOdometer: (data['lastOdometer'] as num?)?.toInt() ??
          (data['currentOdometer'] as num?)?.toInt() ??
          0,
      status: (data['status'] as String?)?.trim() ?? 'Active',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'vehicleID': vehicleID,
      'plateNumber': plateNumber,
      'model': model,
      'driverID': driverID,
      'managerID': managerID,
      'skdsQuotaLimit': skdsQuotaLimit,
      'currentQuotaUsage': currentQuotaUsage,
      'lastOdometer': lastOdometer,
      'status': status,
    };
  }

  static const VehicleModel empty = VehicleModel(
    vehicleID: '',
    plateNumber: '',
    model: '',
    driverID: '',
    managerID: '',
    skdsQuotaLimit: 0.0,
    currentQuotaUsage: 0.0,
    lastOdometer: 0,
    status: 'Unassigned',
  );
}

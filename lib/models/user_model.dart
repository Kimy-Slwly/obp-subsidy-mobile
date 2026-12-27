/// Firestore `users` document model:
/// Fields: userID, username, name, contactNum, email, role ("lorry_driver"), driverID, assignedVehicleID, licenseNo
class UserModel {
  final String userID;
  final String username;
  final String name;
  final String contactNum;
  final String email;
  final String role;
  final String driverID;
  final String assignedVehicleID;
  final String licenseNo;
  final bool mustChangePassword;

  const UserModel({
    required this.userID,
    required this.username,
    required this.name,
    required this.contactNum,
    required this.email,
    required this.role,
    required this.driverID,
    required this.assignedVehicleID,
    required this.licenseNo,
    this.mustChangePassword = false,
  });

  UserModel copyWith({
    String? userID,
    String? username,
    String? name,
    String? contactNum,
    String? email,
    String? role,
    String? driverID,
    String? assignedVehicleID,
    String? licenseNo,
    bool? mustChangePassword,
  }) {
    return UserModel(
      userID: userID ?? this.userID,
      username: username ?? this.username,
      name: name ?? this.name,
      contactNum: contactNum ?? this.contactNum,
      email: email ?? this.email,
      role: role ?? this.role,
      driverID: driverID ?? this.driverID,
      assignedVehicleID: assignedVehicleID ?? this.assignedVehicleID,
      licenseNo: licenseNo ?? this.licenseNo,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }

  // Compatibility getters used by UI widgets
  String get uid => userID;
  String get displayName => name.isNotEmpty ? name : (username.isNotEmpty ? username : email);
  String get driverId => driverID.isNotEmpty ? driverID : userID;
  String? get assignedVehicleId => assignedVehicleID.isNotEmpty ? assignedVehicleID : null;
  String? get phone => contactNum.isNotEmpty ? contactNum : null;

  bool get isDriver => role.trim().toLowerCase() == 'lorry_driver';

  String get initials {
    final clean = displayName.trim();
    if (clean.isEmpty) return 'DR';
    final parts = clean.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
  }

  factory UserModel.fromMap(String docId, Map<String, dynamic> data) {
    final resolvedUserId = (data['userID'] as String?)?.trim();
    final resolvedDriverId = (data['driverID'] as String?)?.trim() ??
        (data['driverId'] as String?)?.trim();
    final resolvedVehicleId = (data['assignedVehicleID'] as String?)?.trim() ??
        (data['assignedVehicleId'] as String?)?.trim() ??
        (data['vehicleID'] as String?)?.trim() ??
        '';
    final resolvedName = (data['name'] as String?)?.trim() ??
        (data['displayName'] as String?)?.trim() ??
        (data['username'] as String?)?.trim() ??
        '';

    return UserModel(
      userID: (resolvedUserId != null && resolvedUserId.isNotEmpty)
          ? resolvedUserId
          : docId,
      username: (data['username'] as String?)?.trim() ?? '',
      name: resolvedName,
      contactNum: (data['contactNum'] as String?)?.trim() ??
          (data['phone'] as String?)?.trim() ??
          '',
      email: (data['email'] as String?)?.trim() ?? '',
      role: (data['role'] as String?)?.trim() ?? '',
      driverID: (resolvedDriverId != null && resolvedDriverId.isNotEmpty)
          ? resolvedDriverId
          : docId,
      assignedVehicleID: resolvedVehicleId,
      licenseNo: (data['licenseNo'] as String?)?.trim() ?? '',
      mustChangePassword: data['mustChangePassword'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userID': userID,
      'username': username,
      'name': name,
      'contactNum': contactNum,
      'email': email,
      'role': role,
      'driverID': driverID,
      'assignedVehicleID': assignedVehicleID,
      'licenseNo': licenseNo,
      'mustChangePassword': mustChangePassword,
    };
  }

  static const UserModel empty = UserModel(
    userID: '',
    username: '',
    name: '',
    contactNum: '',
    email: '',
    role: '',
    driverID: '',
    assignedVehicleID: '',
    licenseNo: '',
    mustChangePassword: false,
  );
}

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../models/driver_model.dart';
import '../../models/fuel_claim_model.dart';
import '../../models/notification_model.dart';
import '../../models/quota_model.dart';
import '../../models/user_model.dart';
import '../../models/vehicle_model.dart';
import '../localization/language_controller.dart';
import '../../services/auth_service.dart';
import '../../services/fuel_claim_service.dart';
import '../../services/notification_service.dart';
import '../../services/vehicle_service.dart';

class AppState extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final VehicleService _vehicleService = VehicleService();
  final FuelClaimService _claimService = FuelClaimService();
  final NotificationService _notificationService = NotificationService();

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<UserModel?>? _userDocSubscription;
  StreamSubscription<VehicleModel?>? _vehicleSubscription;
  StreamSubscription<List<FuelClaimModel>>? _claimsSubscription;
  StreamSubscription<List<NotificationModel>>? _notificationsSubscription;

  bool _isAuthenticated = false;
  bool _isInitializingAuth = true;
  int _currentNavigationIndex = 0;

  UserModel _user = UserModel.empty;
  VehicleModel _assignedVehicle = VehicleModel.empty;
  QuotaModel _quota = QuotaModel.empty();
  DriverPreferences _preferences = DriverPreferences(
    language: LanguageController.instance.shortLabel,
  );

  List<FuelClaimModel> _claims = const [];
  List<NotificationModel> _notifications = const [];

  // Getters
  AuthService get authService => _authService;
  VehicleService get vehicleService => _vehicleService;
  FuelClaimService get claimService => _claimService;
  NotificationService get notificationService => _notificationService;

  bool get isAuthenticated => _isAuthenticated;
  bool get isInitializingAuth => _isInitializingAuth;
  int get currentNavigationIndex => _currentNavigationIndex;
  UserModel get user => _user;
  VehicleModel get assignedVehicle => _assignedVehicle;
  QuotaModel get quota => _quota;
  DriverPreferences get preferences => _preferences;
  List<FuelClaimModel> get claims => List.unmodifiable(_claims);
  List<NotificationModel> get notifications => List.unmodifiable(_notifications);

  String get currentUid =>
      _user.userID.isNotEmpty
          ? _user.userID
          : (FirebaseAuth.instance.currentUser?.uid ?? '');

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  AppState() {
    _listenToAuthState();
  }

  void _listenToAuthState() {
    _authSubscription?.cancel();
    _authSubscription = _authService.firebaseAuthStateChanges.listen(
      (firebaseUser) async {
        if (firebaseUser == null) {
          _clearSessionState();
          _isInitializingAuth = false;
          notifyListeners();
          return;
        }

        final profile = await _authService.fetchUserDoc(
          firebaseUser.uid,
          email: firebaseUser.email,
        );

        if (profile == null || !profile.isDriver) {
          await _authService.signOut();
          _clearSessionState();
          _isInitializingAuth = false;
          notifyListeners();
          return;
        }

        _user = profile;
        _isAuthenticated = true;
        _isInitializingAuth = false;
        _subscribeToLiveFirestoreStreams(profile);
        notifyListeners();
      },
      onError: (_) {
        _isInitializingAuth = false;
        notifyListeners();
      },
    );
  }

  void _subscribeToLiveFirestoreStreams(UserModel profile) {
    // 1. Live Driver Profile stream (`users/{uid}`)
    _userDocSubscription?.cancel();
    _userDocSubscription =
        _authService.watchUserProfile(profile.userID).listen((updatedUser) {
      if (updatedUser != null) {
        final prevVehicleId = _user.assignedVehicleID;
        _user = updatedUser;
        if (updatedUser.assignedVehicleID != prevVehicleId) {
          _subscribeToVehicle(updatedUser);
        }
        notifyListeners();
      }
    });

    // 2. Live Assigned Vehicle stream (`vehicles/{assignedVehicleID}`)
    _subscribeToVehicle(profile);

    // 3. Live Fuel Claims stream (`fuelClaims` where `driverID == uid`)
    _claimsSubscription?.cancel();
    _claimsSubscription = _claimService
        .watchDriverClaims(uid: profile.userID, driverID: profile.driverID)
        .listen((claimsList) {
      _claims = claimsList;
      notifyListeners();
    });

    // 4. Live Notifications stream (`notifications` where `userID == uid`)
    _notificationsSubscription?.cancel();
    _notificationsSubscription = _notificationService
        .watchUserNotifications(uid: profile.userID, driverID: profile.driverID)
        .listen((notifs) {
      _notifications = notifs;
      notifyListeners();
    });
  }

  void _subscribeToVehicle(UserModel profile) {
    _vehicleSubscription?.cancel();
    _vehicleSubscription = _vehicleService
        .watchAssignedVehicle(
          assignedVehicleID: profile.assignedVehicleID,
          driverUid: profile.userID,
          driverID: profile.driverID,
        )
        .listen((veh) {
      _assignedVehicle = veh ?? VehicleModel.empty;
      _quota = QuotaModel(
        currentBalance: _assignedVehicle.remainingQuota,
        monthlyLimit: _assignedVehicle.skdsQuotaLimit,
        resetDaysRemaining: QuotaModel.calcDaysRemaining(),
        resetDate: QuotaModel.formatNextResetDate(),
      );
      notifyListeners();
    });
  }

  void _clearSessionState() {
    _userDocSubscription?.cancel();
    _vehicleSubscription?.cancel();
    _claimsSubscription?.cancel();
    _notificationsSubscription?.cancel();
    _isAuthenticated = false;
    _currentNavigationIndex = 0;
    _user = UserModel.empty;
    _assignedVehicle = VehicleModel.empty;
    _quota = QuotaModel.empty();
    _claims = const [];
    _notifications = const [];
  }

  void setNavigationIndex(int index) {
    if (_currentNavigationIndex != index) {
      _currentNavigationIndex = index;
      notifyListeners();
    }
  }

  Future<void> login(String emailOrUsername, String password) async {
    final loggedUser = await _authService.signIn(
      emailOrUsername: emailOrUsername,
      password: password,
    );

    _user = loggedUser;
    _isAuthenticated = true;
    _currentNavigationIndex = 0;
    _subscribeToLiveFirestoreStreams(loggedUser);
    notifyListeners();
  }

  Future<void> logout() async {
    await _authService.signOut();
    _clearSessionState();
    notifyListeners();
  }

  Future<bool> checkIsDuplicateImageHash(String imageHash) async {
    return _claimService.checkIsDuplicateImageHash(imageHash);
  }

  Future<FuelClaimModel> submitNewClaim({
    required String stationName,
    required String geofenceStatus,
    required String gpsLocation,
    required double latitude,
    required double longitude,
    required double dieselLitres,
    required int ocrMileage,
    required int previousOdometer,
    required int distanceTravelled,
    required double kmPerLitre,
    required double ocrConfidencePercent,
    required String receiptPhotoBase64,
    required String imageHash,
    required String captureSource,
    required bool isAnomaly,
    required String anomalyReason,
  }) async {
    final claim = await _claimService.submitClaim(
      driverID: currentUid,
      driverName: _user.displayName,
      vehicleID: _assignedVehicle.vehicleID,
      plateNumber: _assignedVehicle.plateNumber,
      managerID: _assignedVehicle.managerID,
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
      ocrConfidencePercent: ocrConfidencePercent,
      receiptPhotoBase64: receiptPhotoBase64,
      imageHash: imageHash,
      captureSource: captureSource,
      isAnomaly: isAnomaly,
      anomalyReason: anomalyReason,
    );
    notifyListeners();
    return claim;
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _notificationService.markAsRead(notificationId);
  }

  Future<void> markAllNotificationsRead() async {
    await _notificationService.markAllAsRead(
      uid: currentUid,
      driverID: _user.driverID,
    );
  }

  void toggleBiometrics(bool val) {
    _preferences = _preferences.copyWith(biometricEnabled: val);
    notifyListeners();
  }

  void toggleAutoFlash(bool val) {
    _preferences = _preferences.copyWith(autoFlashEnabled: val);
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    await LanguageController.instance.setLanguage(lang);
    _preferences = _preferences.copyWith(
      language: LanguageController.instance.shortLabel,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _userDocSubscription?.cancel();
    _vehicleSubscription?.cancel();
    _claimsSubscription?.cancel();
    _notificationsSubscription?.cancel();
    super.dispose();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState super.notifier,
    required super.child,
  });

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'No AppStateScope found in context');
    return scope!.notifier!;
  }
}

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'firebase_service.dart';

class UnauthorizedRoleException implements Exception {
  final String message;
  const UnauthorizedRoleException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  /// Raw Firebase Auth user stream for session persistence
  Stream<User?> get firebaseAuthStateChanges {
    if (!FirebaseService.isInitialized) {
      return const Stream<User?>.empty();
    }
    return _auth.authStateChanges();
  }

  /// Real-time Firestore `users/{uid}` document stream
  Stream<UserModel?> watchUserProfile(String uid) {
    if (!FirebaseService.isInitialized || uid.isEmpty) {
      return Stream.value(_currentUser);
    }

    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .asyncMap((snapshot) async {
      if (snapshot.exists && snapshot.data() != null) {
        final model = UserModel.fromMap(snapshot.id, snapshot.data()!);
        _currentUser = model;
        return model;
      }
      // Fallback lookup by userID field
      final query = await _firestore
          .collection('users')
          .where('userID', isEqualTo: uid)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        final model = UserModel.fromMap(doc.id, doc.data());
        _currentUser = model;
        return model;
      }
      return _currentUser;
    });
  }

  /// Authenticates via `FirebaseAuth.instance.signInWithEmailAndPassword`
  /// and strictly enforces `users/{uid}.role == "lorry_driver"`.
  Future<UserModel> signIn({
    required String emailOrUsername,
    required String password,
  }) async {
    if (!FirebaseService.isInitialized) {
      await FirebaseService.initialize();
    }

    final cleanInput = emailOrUsername.trim();
    String resolvedEmail = cleanInput;

    // If the driver entered a username or driverID instead of an email, look up their email in Firestore `users`
    if (!cleanInput.contains('@')) {
      resolvedEmail = await _resolveEmailFromIdentifier(cleanInput);
    }

    debugPrint('[AuthService] Signing in with Firebase Auth for: $resolvedEmail');

    final UserCredential credential = await _auth.signInWithEmailAndPassword(
      email: resolvedEmail,
      password: password,
    );

    final User? firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw Exception('Authentication failed: Firebase user is null.');
    }

    // Fetch `users/{uid}` and verify `role == "lorry_driver"`
    final UserModel? userModel = await fetchUserDoc(
      firebaseUser.uid,
      email: firebaseUser.email ?? resolvedEmail,
    );

    if (userModel == null) {
      await _auth.signOut();
      _currentUser = null;
      throw const UnauthorizedRoleException(
        'Access Denied: No driver profile found in Firestore users collection for this account.',
      );
    }

    if (!userModel.isDriver) {
      debugPrint(
        '[AuthService] Role Guard Blocked: user ${userModel.userID} has role="${userModel.role}"',
      );
      await _auth.signOut();
      _currentUser = null;
      throw UnauthorizedRoleException(
        'Access Denied: Account role "${userModel.role}" is not authorized. Only accounts with role "lorry_driver" can sign in to the OBP Driver Hub.',
      );
    }

    _currentUser = userModel;
    return userModel;
  }

  Future<String> _resolveEmailFromIdentifier(String identifier) async {
    try {
      final byUsername = await _firestore
          .collection('users')
          .where('username', isEqualTo: identifier)
          .limit(1)
          .get();
      if (byUsername.docs.isNotEmpty) {
        final email = (byUsername.docs.first.data()['email'] as String?)?.trim();
        if (email != null && email.isNotEmpty) return email;
      }

      final byDriverId = await _firestore
          .collection('users')
          .where('driverID', isEqualTo: identifier)
          .limit(1)
          .get();
      if (byDriverId.docs.isNotEmpty) {
        final email = (byDriverId.docs.first.data()['email'] as String?)?.trim();
        if (email != null && email.isNotEmpty) return email;
      }
    } catch (e) {
      debugPrint('[AuthService] Identifier lookup fallback: $e');
    }

    return '${identifier.toLowerCase().replaceAll(' ', '')}@obp.com.my';
  }

  Future<UserModel?> fetchUserDoc(String uid, {String? email}) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.id, doc.data()!);
      }

      final byUserId = await _firestore
          .collection('users')
          .where('userID', isEqualTo: uid)
          .limit(1)
          .get();
      if (byUserId.docs.isNotEmpty) {
        return UserModel.fromMap(
          byUserId.docs.first.id,
          byUserId.docs.first.data(),
        );
      }

      if (email != null && email.isNotEmpty) {
        final byEmail = await _firestore
            .collection('users')
            .where('email', isEqualTo: email)
            .limit(1)
            .get();
        if (byEmail.docs.isNotEmpty) {
          return UserModel.fromMap(
            byEmail.docs.first.id,
            byEmail.docs.first.data(),
          );
        }
      }
    } catch (e) {
      debugPrint('[AuthService] Error fetching users/$uid: $e');
    }
    return null;
  }

  Future<void> signOut() async {
    if (FirebaseService.isInitialized) {
      await _auth.signOut();
    }
    _currentUser = null;
  }
}

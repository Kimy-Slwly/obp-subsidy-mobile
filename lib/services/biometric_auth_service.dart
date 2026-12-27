import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class SavedBiometricCredentials {
  final String identifier;
  final String password;
  final String displayName;

  const SavedBiometricCredentials({
    required this.identifier,
    required this.password,
    required this.displayName,
  });
}

class BiometricAuthResult {
  final bool success;
  final String? errorCode;
  final String? errorMessage;

  const BiometricAuthResult({
    required this.success,
    this.errorCode,
    this.errorMessage,
  });
}

/// Manages hardware biometric prompts (`local_auth`) and encrypted credential
/// storage (`flutter_secure_storage`) for quick driver cabin login.
class BiometricAuthService {
  static const String _keyEnabled = 'obp_biometric_enabled';
  static const String _keyIdentifier = 'obp_biometric_identifier';
  static const String _keyPassword = 'obp_biometric_password';
  static const String _keyDisplayName = 'obp_biometric_display_name';

  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  /// Checks whether the device has biometric hardware AND at least one enrolled biometric.
  Future<bool> isBiometricAvailable() async {
    try {
      final bool supported = await _localAuth.isDeviceSupported();
      if (!supported) return false;

      final bool canCheck = await _localAuth.canCheckBiometrics;
      if (!canCheck) return false;

      final List<BiometricType> available =
          await _localAuth.getAvailableBiometrics();
      return available.isNotEmpty;
    } catch (e) {
      debugPrint('[BiometricAuthService] Hardware check failed: $e');
      return false;
    }
  }

  /// Returns enrolled biometric types (fingerprint, face, strong, weak).
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      debugPrint('[BiometricAuthService] getAvailableBiometrics error: $e');
      return const [];
    }
  }

  /// Returns true if the driver has enabled biometric login AND encrypted credentials exist.
  Future<bool> isBiometricEnabled() async {
    try {
      final enabled = await _secureStorage.read(key: _keyEnabled);
      if (enabled != 'true') return false;
      final identifier = await _secureStorage.read(key: _keyIdentifier);
      final password = await _secureStorage.read(key: _keyPassword);
      return (identifier != null &&
          identifier.isNotEmpty &&
          password != null &&
          password.isNotEmpty);
    } catch (e) {
      debugPrint('[BiometricAuthService] Failed reading biometric flag: $e');
      return false;
    }
  }

  /// Returns true only when both hardware biometrics and saved credentials are ready.
  Future<bool> canUseSavedBiometricLogin() async {
    final enabled = await isBiometricEnabled();
    if (!enabled) return false;
    return isBiometricAvailable();
  }

  /// Reads the saved driver display name/identifier for display on the Login button.
  Future<String?> getSavedAccountLabel() async {
    try {
      final name = await _secureStorage.read(key: _keyDisplayName);
      if (name != null && name.trim().isNotEmpty) return name.trim();
      final id = await _secureStorage.read(key: _keyIdentifier);
      if (id != null && id.trim().isNotEmpty) return id.trim();
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Prompts the user for Fingerprint / Face ID authentication.
  Future<BiometricAuthResult> authenticate({
    required String localizedReason,
  }) async {
    try {
      final bool authenticated = await _localAuth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      return BiometricAuthResult(success: authenticated);
    } on LocalAuthException catch (e) {
      debugPrint(
        '[BiometricAuthService] LocalAuthException(${e.code}): ${e.description}',
      );
      return BiometricAuthResult(
        success: false,
        errorCode: e.code.name,
        errorMessage: e.description,
      );
    } on PlatformException catch (e) {
      debugPrint(
        '[BiometricAuthService] PlatformException(${e.code}): ${e.message}',
      );
      return BiometricAuthResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.message,
      );
    } catch (e) {
      debugPrint('[BiometricAuthService] Unexpected auth error: $e');
      return BiometricAuthResult(
        success: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Encrypts and saves the driver's login session credentials in secure storage.
  Future<void> saveCredentials({
    required String identifier,
    required String password,
    required String displayName,
  }) async {
    await _secureStorage.write(key: _keyIdentifier, value: identifier.trim());
    await _secureStorage.write(key: _keyPassword, value: password);
    await _secureStorage.write(key: _keyDisplayName, value: displayName.trim());
    await _secureStorage.write(key: _keyEnabled, value: 'true');
  }

  /// Reads decrypted driver credentials after biometric verification succeeds.
  Future<SavedBiometricCredentials?> readCredentials() async {
    try {
      final enabled = await _secureStorage.read(key: _keyEnabled);
      if (enabled != 'true') return null;

      final identifier = await _secureStorage.read(key: _keyIdentifier);
      final password = await _secureStorage.read(key: _keyPassword);
      final displayName = await _secureStorage.read(key: _keyDisplayName) ?? '';

      if (identifier == null ||
          identifier.isEmpty ||
          password == null ||
          password.isEmpty) {
        return null;
      }

      return SavedBiometricCredentials(
        identifier: identifier,
        password: password,
        displayName: displayName,
      );
    } catch (e) {
      debugPrint('[BiometricAuthService] Error reading credentials: $e');
      return null;
    }
  }

  /// Clears all saved biometric credentials and disables biometric login.
  Future<void> clearCredentials() async {
    try {
      await _secureStorage.delete(key: _keyEnabled);
      await _secureStorage.delete(key: _keyIdentifier);
      await _secureStorage.delete(key: _keyPassword);
      await _secureStorage.delete(key: _keyDisplayName);
    } catch (e) {
      debugPrint('[BiometricAuthService] Error clearing credentials: $e');
    }
  }
}

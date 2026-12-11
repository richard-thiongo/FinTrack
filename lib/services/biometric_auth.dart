import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Outcome of attempting to unlock FinTrack with system biometrics/device auth.
enum BiometricUnlockStatus {
  authenticated,
  failedOrCancelled,
  unavailable,
}

/// Abstracts system fingerprint / biometric authentication so it can be
/// exercised reliably on-device and overridden cleanly in widget tests.
class BiometricAuthService {
  BiometricAuthService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<bool> isAvailable() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported || canCheck;
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<BiometricUnlockStatus> authenticate() async {
    try {
      final available = await isAvailable();
      if (!available) {
        return BiometricUnlockStatus.unavailable;
      }
      final didAuthenticate = await _auth.authenticate(
        localizedReason: 'Scan your fingerprint to enter FinTrack',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      return didAuthenticate
          ? BiometricUnlockStatus.authenticated
          : BiometricUnlockStatus.failedOrCancelled;
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.noCredentialsSet ||
          e.code == LocalAuthExceptionCode.noBiometricHardware ||
          e.code == LocalAuthExceptionCode.noBiometricsEnrolled) {
        return BiometricUnlockStatus.unavailable;
      }
      return BiometricUnlockStatus.failedOrCancelled;
    } on PlatformException {
      return BiometricUnlockStatus.failedOrCancelled;
    } on MissingPluginException {
      return BiometricUnlockStatus.unavailable;
    } catch (_) {
      return BiometricUnlockStatus.failedOrCancelled;
    }
  }
}

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/domain/services/app_lock_service.dart';
import 'package:peggy/domain/services/auth_service.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/domain/services/device_session_service.dart';
import 'package:peggy/domain/services/peep_shield_service.dart';

/// Top-level gate managing background auto-lock timeout and multitasking privacy blur
class AppLockGate extends StatefulWidget {
  final Widget child;

  const AppLockGate({required this.child, super.key});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  final AppLockService _lockService = AppLockService();
  final AuthService _authService = AuthService();
  final SupabaseAuthService _supabaseAuth = SupabaseAuthService();

  String _enteredPin = '';
  bool _isAuthenticating = false;
  String? _errorMessage;
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lockService.initialize();
    _checkBiometrics();
    _syncDeviceSession();
    PeepShieldService().initialize();
  }

  /// Heartbeat this device in the session registry; sign out if it was revoked remotely.
  Future<void> _syncDeviceSession() async {
    try {
      if (_supabaseAuth.currentSession == null) return;
      final stillValid = await DeviceSessionService().registerCurrentDevice();
      if (!stillValid) {
        await _supabaseAuth.signOut();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkBiometrics() async {
    final available = await _authService.isBiometricAvailable();
    if (mounted) {
      setState(() => _biometricAvailable = available);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final hasSession = _supabaseAuth.currentSession != null;

    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _lockService.onAppBackgrounded(hasActiveSession: hasSession);
    } else if (state == AppLifecycleState.resumed) {
      _lockService.onAppResumed(hasActiveSession: hasSession);
      _syncDeviceSession();

      // If app is locked and biometric is enabled, auto-prompt biometric on resume
      if (_lockService.isLocked && _lockService.isBiometricEnabled && _biometricAvailable) {
        Future.delayed(const Duration(milliseconds: 250), () {
          if (mounted && _lockService.isLocked && !_isAuthenticating) {
            _triggerBiometricUnlock();
          }
        });
      }
    }
  }

  Future<void> _triggerBiometricUnlock() async {
    if (_isAuthenticating) return;
    setState(() {
      _isAuthenticating = true;
      _errorMessage = null;
    });

    try {
      final success = await _authService.authenticate();
      if (success && mounted) {
        _enteredPin = '';
        _lockService.unlock();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Biometric authentication failed');
      }
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  void _onDigitPressed(String digit) {
    if (_enteredPin.length < 6) {
      setState(() {
        _enteredPin += digit;
        _errorMessage = null;
      });

      if (_enteredPin.length == 6) {
        _verifyEnteredPin(_enteredPin);
      }
    }
  }

  void _onBackspacePressed() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
        _errorMessage = null;
      });
    }
  }

  Future<void> _verifyEnteredPin(String pin) async {
    final currentUserId = _supabaseAuth.currentUser?.id;
    if (currentUserId == null) {
      _lockService.unlock();
      return;
    }

    setState(() => _isAuthenticating = true);

    try {
      final isValid = await _authService.verifyPIN(pin, currentUserId);
      if (isValid && mounted) {
        setState(() {
          _enteredPin = '';
          _errorMessage = null;
        });
        _lockService.unlock();
      } else if (mounted) {
        setState(() {
          _enteredPin = '';
          _errorMessage = 'Incorrect passcode. Try again.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _enteredPin = '';
          _errorMessage = 'Verification error: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _lockService.isLockedNotifier,
      builder: (context, isLocked, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: _lockService.isPrivacyShieldActiveNotifier,
          builder: (context, isShieldActive, _) {
            final showShield = isShieldActive && !isLocked;

            return Stack(
              fit: StackFit.expand,
              children: [
                // 1. The Underlying Application Content
                widget.child,

                // 2. Multitasking Privacy Shield Overlay (App Switcher protection)
                if (showShield)
                  Positioned.fill(
                    child: _buildPrivacyShieldOverlay(),
                  ),

                // 2b. Peep Shield quick-hide (shake / face-down), opt-in
                ValueListenableBuilder<bool>(
                  valueListenable: PeepShieldService().isHiddenNotifier,
                  builder: (context, hidden, _) {
                    if (!hidden || isLocked) return const SizedBox.shrink();
                    return Positioned.fill(child: _buildPeepShieldOverlay());
                  },
                ),

                // 3. Full App Lock / Passcode Entry Screen
                if (isLocked)
                  Positioned.fill(
                    child: _buildAppLockScreen(),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  /// Small non-blocking chip shown while balances are censored; tap to reveal.
  /// (The figures themselves are masked as `***` by [PeepMask].)
  Widget _buildPeepShieldOverlay() {
    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 84),
          child: Material(
            key: const ValueKey('peep_shield_chip'),
            color: AppColors.darkBg.withValues(alpha: 0.92),
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: PeepShieldService().reveal,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.visibility_off_outlined, color: AppColors.accent, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Balances hidden · tap to show',
                      style: TextStyle(color: Colors.white, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Frosted glass privacy shield to blur sensitive balances in app switcher
  Widget _buildPrivacyShieldOverlay() {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Container(
        color: AppColors.darkBg.withValues(alpha: 0.88),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.3), width: 1.5),
              ),
              child: const Icon(Icons.shield_outlined, color: AppColors.accent, size: 48),
            ),
            const SizedBox(height: 18),
            const Text(
              'Peggy Financial Guard',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Financial data protected in app switcher',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
                decoration: TextDecoration.none,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Passcode Entry & Biometric Unlock Screen
  Widget _buildAppLockScreen() {
    return Material(
      color: AppColors.darkBg,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 12),
                // Logo with Lock badge
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(Icons.wallet, size: 44, color: AppColors.accent),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.darkBg, width: 2),
                      ),
                      child: const Icon(Icons.lock, size: 14, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Welcome Back',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your 6-digit passcode to unlock Peggy',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),

                // PIN Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(6, (index) {
                    final isFilled = index < _enteredPin.length;
                    return Container(
                      width: 14,
                      height: 14,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFilled ? AppColors.accent : Colors.white.withValues(alpha: 0.18),
                        border: Border.all(
                          color: isFilled ? AppColors.accent : Colors.white.withValues(alpha: 0.3),
                          width: 1.2,
                        ),
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 16),
                // Error / Status Message
                SizedBox(
                  height: 22,
                  child: _errorMessage != null
                      ? Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.w600),
                        )
                      : (_isAuthenticating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                            )
                          : const SizedBox.shrink()),
                ),

                const SizedBox(height: 20),

                // Numeric Keypad
                Column(
                  children: [
                    _buildKeypadRow(['1', '2', '3']),
                    const SizedBox(height: 14),
                    _buildKeypadRow(['4', '5', '6']),
                    const SizedBox(height: 14),
                    _buildKeypadRow(['7', '8', '9']),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Biometric button
                        if (_lockService.isBiometricEnabled && _biometricAvailable)
                          _buildSpecialKeypadButton(
                            icon: Icons.fingerprint,
                            onTap: _triggerBiometricUnlock,
                          )
                        else
                          const SizedBox(width: 64, height: 64),

                        _buildKeypadDigit('0'),

                        _buildSpecialKeypadButton(
                          icon: Icons.backspace_outlined,
                          onTap: _onBackspacePressed,
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                // Emergency Sign Out option
                TextButton(
                  onPressed: () async {
                    _lockService.unlock();
                    await _supabaseAuth.signOut();
                  },
                  child: Text(
                    'Forgot Passcode? Sign Out',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map((d) => _buildKeypadDigit(d)).toList(),
    );
  }

  Widget _buildKeypadDigit(String digit) {
    return InkWell(
      onTap: () => _onDigitPressed(digit),
      borderRadius: BorderRadius.circular(32),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          shape: BoxShape.circle,
        ),
        child: Text(
          digit,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildSpecialKeypadButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(32),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white.withValues(alpha: 0.8), size: 24),
      ),
    );
  }
}

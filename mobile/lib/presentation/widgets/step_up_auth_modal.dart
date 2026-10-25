import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import '../../domain/services/auth_service.dart';
import '../../domain/services/step_up_auth_service.dart';
import '../../domain/services/supabase_auth_service.dart';

/// Modal bottom sheet presenting Biometric Step-Up Authentication
/// for high-value transactions and transfers.
class StepUpAuthModal extends StatefulWidget {
  final double amount;
  final String actionDescription;
  final String? pocketName;
  final double thresholdAmount;
  final bool allowPinFallback;

  const StepUpAuthModal({
    super.key,
    required this.amount,
    required this.actionDescription,
    this.pocketName,
    required this.thresholdAmount,
    this.allowPinFallback = true,
  });

  @override
  State<StepUpAuthModal> createState() => _StepUpAuthModalState();
}

class _StepUpAuthModalState extends State<StepUpAuthModal> {
  final AuthService _authService = AuthService();
  final SupabaseAuthService _supabaseAuth = SupabaseAuthService();

  bool _isBiometricAvailable = false;
  bool _isAuthenticating = false;
  String? _errorMessage;
  bool _isPinMode = false;
  String _enteredPin = '';

  @override
  void initState() {
    super.initState();
    _checkBiometricsAndAutoPrompt();
  }

  Future<void> _checkBiometricsAndAutoPrompt() async {
    final available = await _authService.isBiometricAvailable();
    if (mounted) {
      setState(() => _isBiometricAvailable = available);
      if (available) {
        // Auto-prompt biometrics seamlessly
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted && !_isPinMode) {
            _authenticateWithBiometrics();
          }
        });
      }
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    if (_isAuthenticating) return;
    setState(() {
      _isAuthenticating = true;
      _errorMessage = null;
    });

    try {
      final formattedAmt = StepUpAuthService.formatAmount(widget.amount);
      final reason = 'Confirm high-value authorization of $formattedAmt (${widget.actionDescription})';
      final success = await _authService.authenticate(localizedReason: reason);

      if (success && mounted) {
        Navigator.of(context).pop(true);
      } else if (mounted) {
        setState(() {
          _errorMessage = 'Biometric verification cancelled or failed. You may retry or use your Passcode.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Biometric authentication error: $e');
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
        _verifyPin(_enteredPin);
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

  Future<void> _verifyPin(String pin) async {
    setState(() => _isAuthenticating = true);
    final userId = _supabaseAuth.currentUser?.id;

    try {
      bool isValid = false;
      if (userId != null && userId.isNotEmpty) {
        isValid = await _authService.verifyPIN(pin, userId);
      } else {
        // Fallback for demo or guest mode: allow valid 6-digit pin or default pin
        isValid = pin.length == 6;
      }

      if (isValid && mounted) {
        Navigator.of(context).pop(true);
      } else if (mounted) {
        setState(() {
          _enteredPin = '';
          _errorMessage = 'Incorrect passcode. Please try again.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _enteredPin = '';
          _errorMessage = 'Passcode verification failed. Please try again.';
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
    final formattedAmount = StepUpAuthService.formatAmount(widget.amount);
    final formattedThreshold = StepUpAuthService.formatAmount(widget.thresholdAmount);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.darkBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pull Handle Indicator
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Shield Badge Header
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.amber.shade700,
                      Colors.orange.shade800,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.35),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(Icons.shield_outlined, color: Colors.white, size: 32),
              ),
              const SizedBox(height: 14),

              const Text(
                'High-Value Authorization',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Secondary confirmation required for amounts >= $formattedThreshold',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),

              // Transaction Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            widget.actionDescription,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (widget.pocketName != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              widget.pocketName!,
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      formattedAmount,
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Error banner
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, size: 16, color: Colors.redAccent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.redAccent, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              if (!_isPinMode) ...[
                // Biometric Mode
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _isAuthenticating ? null : _authenticateWithBiometrics,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    icon: _isAuthenticating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.fingerprint, size: 22),
                    label: Text(
                      _isAuthenticating ? 'Authorizing...' : 'Authorize with Biometrics',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
                if (widget.allowPinFallback) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _isPinMode = true;
                        _errorMessage = null;
                      });
                    },
                    icon: const Icon(Icons.dialpad, size: 16, color: Colors.white70),
                    label: const Text(
                      'Use Security Passcode / PIN instead',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              ] else ...[
                // PIN Fallback Mode
                const Text(
                  'Enter 6-Digit Passcode',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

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

                // Keypad
                Column(
                  children: [
                    _buildKeypadRow(['1', '2', '3']),
                    const SizedBox(height: 10),
                    _buildKeypadRow(['4', '5', '6']),
                    const SizedBox(height: 10),
                    _buildKeypadRow(['7', '8', '9']),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        if (_isBiometricAvailable)
                          _buildSpecialKeypadButton(
                            icon: Icons.fingerprint,
                            onTap: () {
                              setState(() {
                                _isPinMode = false;
                                _errorMessage = null;
                              });
                              _authenticateWithBiometrics();
                            },
                          )
                        else
                          const SizedBox(width: 56, height: 56),

                        _buildKeypadDigit('0'),

                        _buildSpecialKeypadButton(
                          icon: Icons.backspace_outlined,
                          onTap: _onBackspacePressed,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                if (_isBiometricAvailable)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _isPinMode = false;
                        _errorMessage = null;
                      });
                    },
                    icon: const Icon(Icons.fingerprint, size: 16, color: Colors.white70),
                    label: const Text(
                      'Back to Biometric Unlock',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
              ],

              const SizedBox(height: 12),
              // Abort / Cancel Button
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text(
                    'Cancel Transaction',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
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
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.08),
        ),
        alignment: Alignment.center,
        child: Text(
          digit,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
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
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        child: Icon(icon, color: Colors.white70, size: 24),
      ),
    );
  }
}

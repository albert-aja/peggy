import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';

class PINEntryScreen extends StatefulWidget {
  final Function(String) onPINSubmitted;
  final VoidCallback? onBiometricTap;
  final VoidCallback? onForgotPIN;
  final String title;
  final String subtitle;
  final bool showForgotPIN;
  final bool showBiometricBtn;

  const PINEntryScreen({
    super.key,
    required this.onPINSubmitted,
    this.onBiometricTap,
    this.onForgotPIN,
    this.title = 'Enter your passcode',
    this.subtitle = '',
    this.showForgotPIN = true,
    this.showBiometricBtn = true,
  });

  @override
  State<PINEntryScreen> createState() => _PINEntryScreenState();
}

class _PINEntryScreenState extends State<PINEntryScreen> {
  String _pin = '';
  late List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _focusNodes = List.generate(6, (index) => FocusNode());
  }

  @override
  void dispose() {
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _addDigit(String digit) {
    if (_pin.length < 6) {
      setState(() {
        _pin += digit;
      });

      // Auto-submit when 6 digits entered
      if (_pin.length == 6) {
        Future.delayed(const Duration(milliseconds: 300), () {
          widget.onPINSubmitted(_pin);
        });
      }
    }
  }

  void _removeDigit() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              // Version or Logo
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: Text(
                    'v 1.0.0',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Wallet Icon
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.wallet,
                  size: 44,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 20),
              // Title
              Text(
                widget.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (widget.subtitle.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  widget.subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              // PIN Indicator Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  6,
                  (index) => Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: index < _pin.length
                          ? AppColors.accent
                          : Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              // Number Pad
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Row 1: 1, 2, 3
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildPINButton('1'),
                      _buildPINButton('2'),
                      _buildPINButton('3'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Row 2: 4, 5, 6
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildPINButton('4'),
                      _buildPINButton('5'),
                      _buildPINButton('6'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Row 3: 7, 8, 9
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildPINButton('7'),
                      _buildPINButton('8'),
                      _buildPINButton('9'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Row 4: Fingerprint, 0, Backspace
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Visibility(
                        visible: widget.showBiometricBtn,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: _buildSpecialButton(
                          icon: Icons.fingerprint,
                          onTap: widget.onBiometricTap ?? () {},
                        ),
                      ),
                      _buildPINButton('0'),
                      _buildSpecialButton(
                        icon: Icons.backspace,
                        onTap: _removeDigit,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Forgot PIN button
              if (widget.showForgotPIN)
                TextButton(
                  onPressed: widget.onForgotPIN,
                  child: Text(
                    'Forgot PIN?',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 14,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPINButton(String digit) {
    return GestureDetector(
      onTap: () => _addDigit(digit),
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.05),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Center(
          child: Text(
            digit,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpecialButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.05),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Center(child: Icon(icon, color: Colors.white, size: 24)),
      ),
    );
  }
}

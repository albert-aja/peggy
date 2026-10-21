import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/domain/services/auth_service.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/forgot_password_screen.dart';
import 'package:peggy/presentation/screens/pin_entry_screen.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_error.dart';
import '../../core/errors/error_mapper.dart';
import '../../core/utils/Helper.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final SupabaseAuthService _supabaseAuthService = SupabaseAuthService();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  bool _showSignUp = false;
  bool _isPasswordVisible = false;
  bool _forcePasswordLogin = false;
  String? _lastUserEmail;
  bool _biometricAvailable = false;

  // Form controllers
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkBiometricAndLastUser();
  }

  void _checkBiometricAndLastUser() async {
    final lastUser = await _authService.getLastUser();
    final isBioAvailable = await _authService.isBiometricAvailable();
    final bioEnabled = lastUser['userId'] != null
        ? await _authService.isBiometricEnabled(lastUser['userId']!)
        : false;

    setState(() {
      _lastUserEmail = lastUser['email'];
      _biometricAvailable = isBioAvailable && bioEnabled;
    });
  }

  void _handleBiometricLogin() async {
    final lastUser = await _authService.getLastUser();
    if (lastUser['userId'] == null) return;

    setState(() => _isLoading = true);

    try {
      final authenticated = await _authService.authenticate();
      if (authenticated) {
        // ignore: use_build_context_synchronously
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/home');
        }
      }
    } catch (e) {
      if (mounted) {
        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Biometric auth failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handlePINLogin() async {
    final lastUser = await _authService.getLastUser();
    if (lastUser['userId'] == null) return;

    if (!mounted) return;

    // ignore: use_build_context_synchronously
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PINEntryScreen(
          onPINSubmitted: (pin) async {
            final verified = await _authService.verifyPIN(
              pin,
              lastUser['userId']!,
            );
            if (verified) {
              if (mounted) {
                // ignore: use_build_context_synchronously
                Navigator.of(context).pop();
                // ignore: use_build_context_synchronously
                Navigator.of(context).pushReplacementNamed('/home');
              }
            } else {
              if (mounted) {
                // ignore: use_build_context_synchronously
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Invalid PIN')));
                // ignore: use_build_context_synchronously
                Navigator.of(context).pop();
              }
            }
          },
          onBiometricTap: _biometricAvailable
              ? () {
                  Navigator.of(context).pop();
                  _handleBiometricLogin();
                }
              : null,
          onForgotPIN: () {
            Navigator.of(context).pop();
            setState(() {
              _forcePasswordLogin = true;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Please sign in with password to manage or reset your PIN.',
                ),
              ),
            );
          },
          title: 'Enter your PIN',
          showForgotPIN: true,
          showBiometricBtn: _biometricAvailable,
        ),
      ),
    );
  }

  Future<void> _handleEmailSignUp() async {
    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    setState(() => _isLoading = true);
    String email = _emailController.text;

    try {
      if (await _authService.checkUserExist(email)) {
        throw const EmailAlreadyExistsError();
      }

      final userId = await _supabaseAuthService.signUpWithEmail(
        email: email,
        password: _passwordController.text,
        displayName: _nameController.text,
      );

      // Save user info for future logins
      await _authService.saveLastUser(userId, email);

      if (mounted) {
        final pinSet = await _authService.isPINSet(userId);
        if (pinSet) {
          Navigator.of(context).pushReplacementNamed('/home');
        } else {
          // Show PIN setup screen
          _showPINSetupDialog(userId);
        }
      }
    } catch (e) {
      if (mounted) {
        final err = ErrorMapper.map(e);

        final message = Helper.getErrorMessage(context, err);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleEmailSignIn() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter email and password')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userId = await _supabaseAuthService.signInWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );

      // Save user info for future logins
      await _authService.saveLastUser(userId, _emailController.text);

      if (mounted) {
        final pinSet = await _authService.isPINSet(userId);
        if (pinSet) {
          Navigator.of(context).pushReplacementNamed('/home');
        } else {
          // Show PIN setup offer
          _showPINSetupDialog(userId);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Sign in failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showPINSetupDialog(String userId) {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.setupPinTitle ?? 'Setup PIN'),
        content: Text(l10n?.setupPinDesc ?? 'Would you like to set up a PIN for faster login?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).pushReplacementNamed('/home');
            },
            child: Text(l10n?.skip ?? 'Skip'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showPINSetupScreen(userId);
            },
            child: Text(l10n?.setPin ?? 'Set PIN'),
          ),
        ],
      ),
    );
  }

  void _showPINSetupScreen(String userId) {
    final l10n = AppLocalizations.of(context);
    // ignore: use_build_context_synchronously
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PINEntryScreen(
          title: l10n?.createPinTitle ?? 'Create your PIN',
          subtitle: l10n?.createPinSubtitle ?? 'You\'ll use this to login faster',
          showForgotPIN: false,
          showBiometricBtn: false,
          onPINSubmitted: (pin) async {
            await _authService.savePIN(userId, pin);

            // Ask about biometric
            if (mounted) {
              // ignore: use_build_context_synchronously
              Navigator.of(context).pop();
              _showBiometricSetupDialog(userId);
            }
          },
        ),
      ),
    );
  }

  void _showBiometricSetupDialog(String userId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enable Biometric'),
        content: const Text(
          'Use fingerprint or face ID for even faster login?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              // ignore: use_build_context_synchronously
              Navigator.pop(context);
              // ignore: use_build_context_synchronously
              Navigator.of(context).pushReplacementNamed('/home');
            },
            child: const Text('Skip'),
          ),
          TextButton(
            onPressed: () async {
              await _authService.enableBiometric(userId);
              if (mounted) {
                // ignore: use_build_context_synchronously
                Navigator.pop(context);
                // ignore: use_build_context_synchronously
                Navigator.of(context).pushReplacementNamed('/home');
              }
            },
            child: const Text('Enable'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);

    try {
      await _supabaseAuthService.signInWithGoogle();

      final currentUser = _supabaseAuthService.currentUser;
      if (currentUser != null && currentUser.email != null) {
        await _authService.saveLastUser(currentUser.id, currentUser.email!);
        if (mounted) {
          final pinSet = await _authService.isPINSet(currentUser.id);
          if (pinSet) {
            Navigator.of(context).pushReplacementNamed('/home');
          } else {
            _showPINSetupDialog(currentUser.id);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google Sign-In failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _openForgotPasswordScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ForgotPasswordScreen(
          initialEmail: _emailController.text.trim(),
        ),
      ),
    );
  }

  Widget _buildLanguageSelectorButton(BuildContext context) {
    ThemeProvider? themeProvider;
    try {
      themeProvider = Provider.of<ThemeProvider>(context);
    } catch (_) {
      themeProvider = null;
    }

    final currentLocale = themeProvider?.locale ??
        Localizations.maybeLocaleOf(context)?.languageCode ??
        'en';
    final isEn = currentLocale == 'en';

    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        backgroundColor: Colors.white.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      icon: const Icon(Icons.language, size: 16),
      label: Text(
        isEn ? 'EN' : 'ID',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
      onPressed: () {
        if (themeProvider != null) {
          final nextLocale = isEn ? 'id' : 'en';
          themeProvider.setLocale(nextLocale);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // If user has previous login with biometric enabled, show quick login
    if (_biometricAvailable && !_showSignUp && !_forcePasswordLogin) {
      return Scaffold(
        backgroundColor: AppColors.darkBg,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, right: 16),
                  child: _buildLanguageSelectorButton(context),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.wallet,
                        size: 60,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      l10n?.welcomeBack ?? 'Welcome back',
                      style: Theme.of(
                        context,
                      ).textTheme.headlineSmall?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _lastUserEmail ?? '',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 48),
                    // Biometric Button
                    _buildLoginButton(
                      icon: Icons.fingerprint,
                      label: l10n?.biometricLogin ?? 'Biometric Login',
                      onTap: _handleBiometricLogin,
                    ),
                    const SizedBox(height: 16),
                    // PIN Button
                    _buildLoginButton(
                      icon: Icons.dialpad,
                      label: l10n?.pinLogin ?? 'PIN Login',
                      onTap: _handlePINLogin,
                    ),
                    const SizedBox(height: 16),
                    // Password Button
                    _buildLoginButton(
                      icon: Icons.lock,
                      label: l10n?.passwordLogin ?? 'Password Login',
                      onTap: () {
                        setState(() => _forcePasswordLogin = true);
                      },
                    ),
                    const SizedBox(height: 32),
                    // Different Account Button
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _forcePasswordLogin = true;
                          _showSignUp = false;
                          _emailController.clear();
                          _passwordController.clear();
                        });
                      },
                      child: Text(
                        l10n?.useDifferentAccount ?? 'Use different account',
                        style: const TextStyle(color: AppColors.accent),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Email/Password Sign In/Up Screen
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          _buildLanguageSelectorButton(context),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _showSignUp
                  ? (l10n?.signUp ?? 'Sign Up')
                  : (l10n?.signIn ?? 'Sign In'),
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 32),
            // Name field (only for sign up)
            if (_showSignUp) ...[
              _buildTextField(
                controller: _nameController,
                label: l10n?.name ?? 'Full Name',
                icon: Icons.person,
              ),
              const SizedBox(height: 16),
            ],
            // Email field
            _buildTextField(
              controller: _emailController,
              label: l10n?.email ?? 'Email',
              icon: Icons.email,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            // Password field
            _buildTextField(
              controller: _passwordController,
              label: l10n?.password ?? 'Password',
              icon: Icons.lock,
              isPassword: true,
              isPasswordVisible: _isPasswordVisible,
              onPasswordToggle: () {
                setState(() => _isPasswordVisible = !_isPasswordVisible);
              },
            ),
            const SizedBox(height: 24),
            // Sign In/Up Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : (_showSignUp ? _handleEmailSignUp : _handleEmailSignIn),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  disabledBackgroundColor: AppColors.accent.withValues(
                    alpha: 0.5,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Text(
                        _showSignUp
                            ? (l10n?.signUp ?? 'Sign Up')
                            : (l10n?.signIn ?? 'Sign In'),
                        style: const TextStyle(
                          color: AppColors.darkBg,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            // Forgot Password link (only for sign in)
            if (!_showSignUp)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _openForgotPasswordScreen,
                  child: Text(
                    l10n?.forgotPassword ?? 'Forgot Password?',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            // OR Divider
            Row(
              children: [
                Expanded(
                  child: Divider(
                    color: Colors.white.withValues(alpha: 0.15),
                    thickness: 1,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    l10n?.or ?? 'OR',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: Divider(
                    color: Colors.white.withValues(alpha: 0.15),
                    thickness: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Google Sign In button
            _buildGoogleButton(l10n),
            const SizedBox(height: 24),
            // Toggle Sign In/Up
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _showSignUp
                      ? (l10n?.haveAccount ?? 'Already have an account?')
                      : (l10n?.noAccount ?? 'Don\'t have an account?'),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _showSignUp = !_showSignUp;
                      _emailController.clear();
                      _passwordController.clear();
                      _nameController.clear();
                    });
                  },
                  child: Text(
                    _showSignUp
                        ? (l10n?.signIn ?? 'Sign In')
                        : (l10n?.signUp ?? 'Sign Up'),
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool isPassword = false,
    bool isPasswordVisible = false,
    VoidCallback? onPasswordToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword && !isPasswordVisible,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
        prefixIcon: Icon(icon, color: AppColors.accent),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                  color: AppColors.accent,
                ),
                onPressed: onPasswordToggle,
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accent),
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
      ),
    );
  }

  Widget _buildLoginButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: _isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.accent, size: 28),
            const SizedBox(width: 16),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withValues(alpha: 0.5),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleButton(dynamic l10n) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: _isLoading ? null : _handleGoogleSignIn,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
          backgroundColor: Colors.white.withValues(alpha: 0.05),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text(
                'G',
                style: TextStyle(
                  color: Color(0xFF4285F4),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              l10n?.signInGoogle ?? 'Sign in with Google',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

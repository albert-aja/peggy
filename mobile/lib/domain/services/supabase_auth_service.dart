import 'package:flutter/foundation.dart';
import 'package:peggy/domain/services/push_notification_service.dart';
import 'package:peggy/domain/services/local_personalization_lifecycle.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAuthService {
  static final SupabaseAuthService _instance = SupabaseAuthService._internal();

  SupabaseClient? _client;

  factory SupabaseAuthService({SupabaseClient? client}) {
    if (client != null) {
      return SupabaseAuthService._withClient(client);
    }
    return _instance;
  }

  SupabaseAuthService._internal();
  SupabaseAuthService._withClient(this._client);

  SupabaseClient get _supabase {
    if (_client != null) return _client!;
    return Supabase.instance.client;
  }

  // Getters
  SupabaseClient get supabaseClient => _supabase;
  User? get currentUser {
    try {
      return _supabase.auth.currentUser;
    } catch (_) {
      return null;
    }
  }
  String? get currentUserId => currentUser?.id;
  String? get currentUserEmail => currentUser?.email;
  bool get isAuthenticated => currentUser != null;

  // Auth state stream
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  /// Get current session
  Session? get currentSession => _supabase.auth.currentSession;

  /// Sign up with email and password
  /// Returns user ID if successful
  Future<String> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'display_name': displayName, 'full_name': displayName},
      );

      if (response.user == null) {
        throw 'Sign up failed: No user returned';
      }

      return response.user!.id;
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Sign up failed: $e';
    }
  }

  /// Sign in with email and password
  /// Returns user ID if successful
  Future<String> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw 'Sign in failed: No user returned';
      }

      return response.user!.id;
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Sign in failed: $e';
    }
  }

  /// Sign in with Google OAuth
  Future<bool> signInWithGoogle({String? redirectTo}) async {
    try {
      final response = await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectTo ?? (kIsWeb ? null : 'io.supabase.peggy://login-callback/'),
      );
      return response;
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Google Sign-In failed: $e';
    }
  }

  /// Sign in with arbitrary OAuth provider
  Future<bool> signInWithOAuth(OAuthProvider provider, {String? redirectTo}) async {
    try {
      final response = await _supabase.auth.signInWithOAuth(
        provider,
        redirectTo: redirectTo ?? (kIsWeb ? null : 'io.supabase.peggy://login-callback/'),
      );
      return response;
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'OAuth Sign-In failed: $e';
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await LocalPersonalizationLifecycle(userScope: currentUserId).beforeSignOut();
      await PushNotificationService().unregisterCurrentDevice();
      await _supabase.auth.signOut();
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Sign out failed: $e';
    }
  }

  /// Reset password - sends reset email or recovery code
  Future<void> resetPassword({required String email, String? redirectTo}) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: redirectTo ?? (kIsWeb ? null : 'io.supabase.peggy://reset-callback/'),
      );
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Reset password failed: $e';
    }
  }

  /// Verify OTP code for password recovery
  Future<bool> verifyPasswordResetOTP({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _supabase.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.recovery,
      );
      return response.session != null;
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Recovery OTP verification failed: $e';
    }
  }

  /// Update user password
  Future<void> updatePassword(String newPassword) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Update password failed: $e';
    }
  }

  /// Update user display name
  Future<void> updateDisplayName(String displayName) async {
    return updateProfile(displayName: displayName);
  }

  /// Update user profile attributes (display name, avatar)
  Future<void> updateProfile({String? displayName, String? avatarUrl}) async {
    try {
      final currentData = Map<String, dynamic>.from(_supabase.auth.currentUser?.userMetadata ?? {});
      if (displayName != null) currentData['display_name'] = displayName;
      if (avatarUrl != null) currentData['avatar_url'] = avatarUrl;

      await _supabase.auth.updateUser(
        UserAttributes(data: currentData),
      );
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Update profile failed: $e';
    }
  }

  /// Refresh current session
  Future<bool> refreshSession() async {
    try {
      final response = await _supabase.auth.refreshSession();
      return response.session != null;
    } on AuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Refresh session failed: $e';
    }
  }

  /// Handle Supabase Auth errors
  String _handleAuthError(AuthException e) {
    switch (e.statusCode) {
      case '400':
        if (e.message.contains('Invalid login credentials')) {
          return 'Invalid email or password.';
        } else if (e.message.contains('User already registered')) {
          return 'Email is already in use.';
        } else if (e.message.contains('Password')) {
          return 'Password does not meet requirements.';
        } else if (e.message.contains('Token has expired') ||
            e.message.contains('otp_expired') ||
            e.message.toLowerCase().contains('invalid')) {
          return 'Recovery code is invalid or has expired.';
        }
        return e.message;
      case '401':
        return 'Unauthorized. Please log in again.';
      case '422':
        if (e.message.contains('same_password') ||
            e.message.contains('different')) {
          return 'New password should be different from your old password.';
        } else if (e.message.contains('invalid_grant')) {
          return 'Invalid credentials or code expired.';
        }
        return e.message;
      case '429':
        return 'Too many attempts. Please try again in a few moments.';
      default:
        return e.message;
    }
  }

  /// Check if email is already registered
  Future<bool> isEmailRegistered(String email) async {
    try {
      // Attempt to sign up with a dummy password to check if email exists
      // This is not ideal, but Supabase doesn't have a direct way to check
      // A better approach is to maintain a users table in database
      // For now, we'll return false as we'll check via database
      return false;
    } catch (e) {
      return false;
    }
  }
}

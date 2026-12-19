import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/app_config.dart';
import 'supabase_service.dart';

/// Authenticated user snapshot exposed to the UI without coupling to SDK types.
@immutable
class NiyataUser {
  final String id;
  final String? email;
  final String? displayName;

  const NiyataUser({required this.id, this.email, this.displayName});

  factory NiyataUser.fromSupabaseUser(User user) {
    final metadata = user.userMetadata;
    final name = metadata?['full_name'] ?? metadata?['name'];
    return NiyataUser(
      id: user.id,
      email: user.email,
      displayName: name is String ? name : null,
    );
  }
}

/// High-level authentication state for optional account access.
enum AuthStatus { unauthenticated, loading, authenticated }

/// Standardized outcome codes for authentication actions.
enum AuthFailureReason {
  notConfigured,
  cancelled,
  missingToken,
  invalidEmail,
  invalidCode,
  expiredCode,
  rateLimited,
  network,
  provider,
  unknown,
}

/// Result returned by explicit user-triggered auth operations.
@immutable
class AuthResult {
  final bool isSuccess;
  final NiyataUser? user;
  final AuthFailureReason? failureReason;
  final String? message;

  const AuthResult._({
    required this.isSuccess,
    this.user,
    this.failureReason,
    this.message,
  });

  const AuthResult.success(NiyataUser user)
    : this._(isSuccess: true, user: user);

  const AuthResult.otpSent() : this._(isSuccess: true);

  const AuthResult.failure(AuthFailureReason reason, String message)
    : this._(isSuccess: false, failureReason: reason, message: message);

  bool get isCancelled => failureReason == AuthFailureReason.cancelled;
}

/// Credentials returned by Google Sign-In before Supabase exchange.
@immutable
class GoogleAuthCredentials {
  final String? idToken;
  final String? accessToken;

  const GoogleAuthCredentials({this.idToken, this.accessToken});
}

/// Thin adapter over [GoogleSignIn] so auth logic can be unit tested.
abstract class GoogleIdentityProvider {
  Future<GoogleAuthCredentials?> signIn({required String serverClientId});
  Future<void> signOut();
}

/// Default Google Sign-In adapter backed by `google_sign_in`.
class DefaultGoogleIdentityProvider implements GoogleIdentityProvider {
  bool _initialized = false;

  Future<void> _ensureInitialized(String serverClientId) async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(serverClientId: serverClientId);
    _initialized = true;
  }

  @override
  Future<GoogleAuthCredentials?> signIn({
    required String serverClientId,
  }) async {
    await _ensureInitialized(serverClientId);
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    String? accessToken;
    try {
      final authz = await account.authorizationClient.authorizationForScopes(
        const ['email', 'profile'],
      );
      accessToken = authz?.accessToken;
    } catch (_) {
      accessToken = null;
    }
    return GoogleAuthCredentials(idToken: idToken, accessToken: accessToken);
  }

  @override
  Future<void> signOut() async {
    if (!_initialized) return;
    await GoogleSignIn.instance.signOut();
  }
}

/// Thin adapter over Supabase Auth session APIs so auth logic is unit testable.
abstract class SupabaseAuthAdapter {
  NiyataUser? get currentUser;
  Stream<NiyataUser?> get onAuthStateChanged;
  Future<NiyataUser?> signInWithGoogleIdToken({
    required String idToken,
    String? accessToken,
  });
  Future<void> sendEmailOtp({required String email});
  Future<NiyataUser?> verifyEmailOtp({
    required String email,
    required String token,
  });
  Future<void> signOut();
}

/// Default adapter backed by the shared [SupabaseService.client].
class DefaultSupabaseAuthAdapter implements SupabaseAuthAdapter {
  SupabaseClient? _client() => SupabaseService.client;

  @override
  NiyataUser? get currentUser {
    final user = _client()?.auth.currentUser;
    return user != null ? NiyataUser.fromSupabaseUser(user) : null;
  }

  @override
  Stream<NiyataUser?> get onAuthStateChanged {
    final client = _client();
    if (client == null) return const Stream<NiyataUser?>.empty();
    return client.auth.onAuthStateChange.map((event) {
      final user = event.session?.user;
      return user != null ? NiyataUser.fromSupabaseUser(user) : null;
    });
  }

  @override
  Future<NiyataUser?> signInWithGoogleIdToken({
    required String idToken,
    String? accessToken,
  }) async {
    final client = _client();
    if (client == null) {
      throw StateError('Supabase is not initialized.');
    }
    final response = await client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
    final user = response.user;
    return user != null ? NiyataUser.fromSupabaseUser(user) : null;
  }

  @override
  Future<void> sendEmailOtp({required String email}) async {
    final client = _client();
    if (client == null) {
      throw StateError('Supabase is not initialized.');
    }
    await client.auth.signInWithOtp(email: email, shouldCreateUser: true);
  }

  @override
  Future<NiyataUser?> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final client = _client();
    if (client == null) {
      throw StateError('Supabase is not initialized.');
    }
    final response = await client.auth.verifyOTP(
      email: email,
      token: token,
      type: OtpType.email,
    );
    final user = response.user;
    return user != null ? NiyataUser.fromSupabaseUser(user) : null;
  }

  @override
  Future<void> signOut() async {
    final client = _client();
    if (client == null) return;
    await client.auth.signOut();
  }
}

/// Manages optional user authentication without affecting offline clock usage.
class AuthService extends ChangeNotifier {
  final AppConfig _config;
  final GoogleIdentityProvider _googleProvider;
  final SupabaseAuthAdapter _supabaseAuth;

  StreamSubscription<NiyataUser?>? _authSubscription;
  AuthStatus _status = AuthStatus.unauthenticated;
  NiyataUser? _currentUser;
  bool _isDisposed = false;

  AuthService({
    AppConfig? config,
    GoogleIdentityProvider? googleProvider,
    SupabaseAuthAdapter? supabaseAuth,
  }) : _config = config ?? AppConfig.fromEnvironment(),
       _googleProvider = googleProvider ?? DefaultGoogleIdentityProvider(),
       _supabaseAuth = supabaseAuth ?? DefaultSupabaseAuthAdapter() {
    restoreSession();
    _authSubscription = _supabaseAuth.onAuthStateChanged.listen(
      _handleAuthStateChange,
      onError: (Object error) {
        debugPrint('Auth state stream error: $error');
      },
    );
  }

  AuthStatus get status => _status;
  NiyataUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _status == AuthStatus.loading;

  /// Restores an existing Supabase session from local persistence if present.
  void restoreSession() {
    final user = _supabaseAuth.currentUser;
    _currentUser = user;
    _status = user != null
        ? AuthStatus.authenticated
        : AuthStatus.unauthenticated;
    _notify();
  }

  /// Signs in using native Google Sign-In and exchanges the ID token with Supabase.
  Future<AuthResult> signInWithGoogle() async {
    if (!_config.isGoogleSignInConfigured) {
      return const AuthResult.failure(
        AuthFailureReason.notConfigured,
        'Google Sign-In is not configured for this build.',
      );
    }
    if (!SupabaseService.isInitialized &&
        _supabaseAuth is DefaultSupabaseAuthAdapter) {
      return const AuthResult.failure(
        AuthFailureReason.notConfigured,
        'Authentication service is currently unavailable.',
      );
    }

    _status = AuthStatus.loading;
    _notify();

    try {
      final credentials = await _googleProvider.signIn(
        serverClientId: _config.googleWebClientId.trim(),
      );
      if (credentials == null) {
        _restoreStatusAfterFailure();
        return const AuthResult.failure(
          AuthFailureReason.cancelled,
          'Sign-in was cancelled.',
        );
      }

      final idToken = credentials.idToken;
      if (idToken == null || idToken.isEmpty) {
        _restoreStatusAfterFailure();
        return const AuthResult.failure(
          AuthFailureReason.missingToken,
          'Could not retrieve Google identity token.',
        );
      }

      final user = await _supabaseAuth.signInWithGoogleIdToken(
        idToken: idToken,
        accessToken: credentials.accessToken,
      );
      if (user == null) {
        _restoreStatusAfterFailure();
        return const AuthResult.failure(
          AuthFailureReason.provider,
          'Authentication did not return a valid session.',
        );
      }

      _currentUser = user;
      _status = AuthStatus.authenticated;
      _notify();
      return AuthResult.success(user);
    } on GoogleSignInException catch (e) {
      _restoreStatusAfterFailure();
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const AuthResult.failure(
          AuthFailureReason.cancelled,
          'Sign-in was cancelled.',
        );
      }
      return AuthResult.failure(
        AuthFailureReason.provider,
        'Google Sign-In failed: ${e.description ?? e.code.name}',
      );
    } on SocketException {
      _restoreStatusAfterFailure();
      return const AuthResult.failure(
        AuthFailureReason.network,
        'No internet connection. Please try again when online.',
      );
    } on TimeoutException {
      _restoreStatusAfterFailure();
      return const AuthResult.failure(
        AuthFailureReason.network,
        'Connection timed out. Please try again.',
      );
    } on AuthException catch (e) {
      _restoreStatusAfterFailure();
      return AuthResult.failure(
        AuthFailureReason.provider,
        e.message.isNotEmpty ? e.message : 'Unable to complete sign-in.',
      );
    } catch (e) {
      _restoreStatusAfterFailure();
      debugPrint('Unexpected Google Sign-In error: $e');
      return const AuthResult.failure(
        AuthFailureReason.unknown,
        'Something went wrong during sign-in.',
      );
    }
  }

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _otpPattern = RegExp(r'^\d{6,8}$');

  /// Sends a one-time verification code to [email] for passwordless sign-in.
  Future<AuthResult> sendEmailOtp(String email) async {
    final normalized = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(normalized)) {
      return const AuthResult.failure(
        AuthFailureReason.invalidEmail,
        'Enter a valid email address.',
      );
    }
    if (!SupabaseService.isInitialized &&
        _supabaseAuth is DefaultSupabaseAuthAdapter) {
      return const AuthResult.failure(
        AuthFailureReason.notConfigured,
        'Authentication service is currently unavailable.',
      );
    }

    _status = AuthStatus.loading;
    _notify();

    try {
      await _supabaseAuth.sendEmailOtp(email: normalized);
      _restoreStatusAfterFailure();
      return const AuthResult.otpSent();
    } on SocketException {
      _restoreStatusAfterFailure();
      return const AuthResult.failure(
        AuthFailureReason.network,
        'No internet connection. Please try again when online.',
      );
    } on TimeoutException {
      _restoreStatusAfterFailure();
      return const AuthResult.failure(
        AuthFailureReason.network,
        'Connection timed out. Please try again.',
      );
    } on AuthException catch (e) {
      _restoreStatusAfterFailure();
      return _mapOtpAuthException(e);
    } catch (e) {
      _restoreStatusAfterFailure();
      debugPrint('Unexpected sendEmailOtp error: $e');
      return const AuthResult.failure(
        AuthFailureReason.unknown,
        'Could not send verification code. Please try again.',
      );
    }
  }

  /// Verifies a one-time email code and resolves the Supabase account identity.
  ///
  /// Identity linking across Google and Email OTP for the same verified email
  /// is handled server-side by Supabase Auth without client-side account merging.
  Future<AuthResult> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedToken = token.trim();

    if (!_emailPattern.hasMatch(normalizedEmail)) {
      return const AuthResult.failure(
        AuthFailureReason.invalidEmail,
        'Enter a valid email address.',
      );
    }
    if (!_otpPattern.hasMatch(normalizedToken)) {
      return const AuthResult.failure(
        AuthFailureReason.invalidCode,
        'Enter the 6-digit verification code from your email.',
      );
    }
    if (!SupabaseService.isInitialized &&
        _supabaseAuth is DefaultSupabaseAuthAdapter) {
      return const AuthResult.failure(
        AuthFailureReason.notConfigured,
        'Authentication service is currently unavailable.',
      );
    }

    _status = AuthStatus.loading;
    _notify();

    try {
      final user = await _supabaseAuth.verifyEmailOtp(
        email: normalizedEmail,
        token: normalizedToken,
      );
      if (user == null) {
        _restoreStatusAfterFailure();
        return const AuthResult.failure(
          AuthFailureReason.provider,
          'Authentication did not return a valid session.',
        );
      }

      _currentUser = user;
      _status = AuthStatus.authenticated;
      _notify();
      return AuthResult.success(user);
    } on SocketException {
      _restoreStatusAfterFailure();
      return const AuthResult.failure(
        AuthFailureReason.network,
        'No internet connection. Please try again when online.',
      );
    } on TimeoutException {
      _restoreStatusAfterFailure();
      return const AuthResult.failure(
        AuthFailureReason.network,
        'Connection timed out. Please try again.',
      );
    } on AuthException catch (e) {
      _restoreStatusAfterFailure();
      return _mapOtpAuthException(e);
    } catch (e) {
      _restoreStatusAfterFailure();
      debugPrint('Unexpected verifyEmailOtp error: $e');
      return const AuthResult.failure(
        AuthFailureReason.unknown,
        'Could not verify code. Please try again.',
      );
    }
  }

  AuthResult _mapOtpAuthException(AuthException e) {
    final msg = e.message.toLowerCase();
    if (e.statusCode == '429' ||
        msg.contains('rate limit') ||
        msg.contains('too many')) {
      return const AuthResult.failure(
        AuthFailureReason.rateLimited,
        'Too many attempts. Please wait a moment and try again.',
      );
    }
    if (msg.contains('expired')) {
      return const AuthResult.failure(
        AuthFailureReason.expiredCode,
        'This code has expired. Request a new one.',
      );
    }
    if (msg.contains('invalid') || msg.contains('token')) {
      return const AuthResult.failure(
        AuthFailureReason.invalidCode,
        'Invalid verification code. Please check and try again.',
      );
    }
    return AuthResult.failure(
      AuthFailureReason.provider,
      e.message.isNotEmpty ? e.message : 'Unable to complete verification.',
    );
  }

  /// Signs out from both Supabase and Google Sign-In.
  Future<void> signOut() async {
    _status = AuthStatus.loading;
    _notify();
    try {
      await _supabaseAuth.signOut();
    } catch (e) {
      debugPrint('Supabase sign-out error: $e');
    }
    try {
      await _googleProvider.signOut();
    } catch (e) {
      debugPrint('Google sign-out error: $e');
    }
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    _notify();
  }

  void _handleAuthStateChange(NiyataUser? user) {
    _currentUser = user;
    _status = user != null
        ? AuthStatus.authenticated
        : AuthStatus.unauthenticated;
    _notify();
  }

  void _restoreStatusAfterFailure() {
    _status = _currentUser != null
        ? AuthStatus.authenticated
        : AuthStatus.unauthenticated;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _authSubscription?.cancel();
    super.dispose();
  }
}

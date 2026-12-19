import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:niyata/app/app_config.dart';
import 'package:niyata/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeGoogleProvider implements GoogleIdentityProvider {
  Future<GoogleAuthCredentials?> Function(String serverClientId)? onSignIn;
  bool signedOut = false;

  @override
  Future<GoogleAuthCredentials?> signIn({required String serverClientId}) {
    final handler = onSignIn;
    if (handler == null) return Future.value(null);
    return handler(serverClientId);
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
  }
}

class _FakeSupabaseAuth implements SupabaseAuthAdapter {
  final StreamController<NiyataUser?> _controller =
      StreamController<NiyataUser?>.broadcast();
  NiyataUser? user;
  Future<NiyataUser?> Function(String idToken, String? accessToken)? onSignIn;
  Future<void> Function(String email)? onSendOtp;
  Future<NiyataUser?> Function(String email, String token)? onVerifyOtp;
  bool signedOut = false;

  @override
  NiyataUser? get currentUser => user;

  @override
  Stream<NiyataUser?> get onAuthStateChanged => _controller.stream;

  void emit(NiyataUser? next) {
    user = next;
    _controller.add(next);
  }

  @override
  Future<NiyataUser?> signInWithGoogleIdToken({
    required String idToken,
    String? accessToken,
  }) async {
    final handler = onSignIn;
    if (handler == null) return null;
    final next = await handler(idToken, accessToken);
    user = next;
    return next;
  }

  @override
  Future<void> sendEmailOtp({required String email}) async {
    final handler = onSendOtp;
    if (handler != null) {
      await handler(email);
    }
  }

  @override
  Future<NiyataUser?> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final handler = onVerifyOtp;
    if (handler == null) return null;
    final next = await handler(email, token);
    user = next;
    return next;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
    user = null;
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  const configured = AppConfig(
    supabaseUrl: 'https://example.supabase.co',
    supabaseAnonKey: 'public-anon-key',
    googleWebClientId: 'web-client-id.apps.googleusercontent.com',
  );
  const sampleUser = NiyataUser(
    id: 'user-123',
    email: 'test@example.com',
    displayName: 'Test User',
  );

  late _FakeGoogleProvider googleProvider;
  late _FakeSupabaseAuth supabaseAuth;
  late AuthService service;

  setUp(() {
    googleProvider = _FakeGoogleProvider();
    supabaseAuth = _FakeSupabaseAuth();
    service = AuthService(
      config: configured,
      googleProvider: googleProvider,
      supabaseAuth: supabaseAuth,
    );
  });

  tearDown(() async {
    service.dispose();
    await supabaseAuth.dispose();
  });

  test('starts unauthenticated when no existing session is present', () {
    expect(service.status, AuthStatus.unauthenticated);
    expect(service.isAuthenticated, isFalse);
    expect(service.currentUser, isNull);
  });

  test('restores existing Supabase session on creation', () async {
    supabaseAuth.user = sampleUser;
    final restored = AuthService(
      config: configured,
      googleProvider: googleProvider,
      supabaseAuth: supabaseAuth,
    );
    addTearDown(restored.dispose);

    expect(restored.status, AuthStatus.authenticated);
    expect(restored.isAuthenticated, isTrue);
    expect(restored.currentUser?.id, 'user-123');
    expect(restored.currentUser?.email, 'test@example.com');
  });

  test('returns notConfigured when Google Web client ID is missing', () async {
    final unconfigured = AuthService(
      config: const AppConfig(
        supabaseUrl: 'https://example.supabase.co',
        supabaseAnonKey: 'public-anon-key',
      ),
      googleProvider: googleProvider,
      supabaseAuth: supabaseAuth,
    );
    addTearDown(unconfigured.dispose);

    final result = await unconfigured.signInWithGoogle();
    expect(result.isSuccess, isFalse);
    expect(result.failureReason, AuthFailureReason.notConfigured);
    expect(unconfigured.status, AuthStatus.unauthenticated);
  });

  test('signs in with Google and updates auth state on success', () async {
    String? receivedClientId;
    String? receivedIdToken;
    String? receivedAccessToken;

    googleProvider.onSignIn = (clientId) async {
      receivedClientId = clientId;
      return const GoogleAuthCredentials(
        idToken: 'id-token-abc',
        accessToken: 'access-token-xyz',
      );
    };
    supabaseAuth.onSignIn = (idToken, accessToken) async {
      receivedIdToken = idToken;
      receivedAccessToken = accessToken;
      return sampleUser;
    };

    final result = await service.signInWithGoogle();

    expect(result.isSuccess, isTrue);
    expect(result.user?.id, 'user-123');
    expect(receivedClientId, configured.googleWebClientId);
    expect(receivedIdToken, 'id-token-abc');
    expect(receivedAccessToken, 'access-token-xyz');
    expect(service.status, AuthStatus.authenticated);
    expect(service.isAuthenticated, isTrue);
  });

  test('handles user cancellation via null credentials', () async {
    googleProvider.onSignIn = (_) async => null;

    final result = await service.signInWithGoogle();

    expect(result.isSuccess, isFalse);
    expect(result.isCancelled, isTrue);
    expect(service.status, AuthStatus.unauthenticated);
  });

  test('handles user cancellation via GoogleSignInException', () async {
    googleProvider.onSignIn = (_) async {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );
    };

    final result = await service.signInWithGoogle();

    expect(result.isSuccess, isFalse);
    expect(result.isCancelled, isTrue);
    expect(service.status, AuthStatus.unauthenticated);
  });

  test('handles missing Google ID token', () async {
    googleProvider.onSignIn = (_) async => const GoogleAuthCredentials();

    final result = await service.signInWithGoogle();

    expect(result.isSuccess, isFalse);
    expect(result.failureReason, AuthFailureReason.missingToken);
    expect(service.status, AuthStatus.unauthenticated);
  });

  test('handles network failures cleanly', () async {
    googleProvider.onSignIn = (_) async {
      throw const SocketException('Network unreachable');
    };

    final result = await service.signInWithGoogle();

    expect(result.isSuccess, isFalse);
    expect(result.failureReason, AuthFailureReason.network);
    expect(service.status, AuthStatus.unauthenticated);
  });

  test('handles Supabase AuthException as provider error', () async {
    googleProvider.onSignIn = (_) async =>
        const GoogleAuthCredentials(idToken: 'id-token-abc');
    supabaseAuth.onSignIn = (_, _) async {
      throw const AuthException('Invalid Google token');
    };

    final result = await service.signInWithGoogle();

    expect(result.isSuccess, isFalse);
    expect(result.failureReason, AuthFailureReason.provider);
    expect(result.message, 'Invalid Google token');
    expect(service.status, AuthStatus.unauthenticated);
  });

  test('reacts to auth state stream updates', () async {
    supabaseAuth.emit(sampleUser);
    await Future<void>.delayed(Duration.zero);

    expect(service.status, AuthStatus.authenticated);
    expect(service.currentUser?.email, 'test@example.com');

    supabaseAuth.emit(null);
    await Future<void>.delayed(Duration.zero);

    expect(service.status, AuthStatus.unauthenticated);
    expect(service.currentUser, isNull);
  });

  test('signs out from both Supabase and Google providers', () async {
    supabaseAuth.user = sampleUser;
    service.restoreSession();
    expect(service.isAuthenticated, isTrue);

    await service.signOut();

    expect(supabaseAuth.signedOut, isTrue);
    expect(googleProvider.signedOut, isTrue);
    expect(service.isAuthenticated, isFalse);
    expect(service.status, AuthStatus.unauthenticated);
  });

  group('Email OTP and account linking', () {
    test('rejects invalid email before calling Supabase', () async {
      var called = false;
      supabaseAuth.onSendOtp = (_) async => called = true;

      final result = await service.sendEmailOtp('not-an-email');

      expect(result.isSuccess, isFalse);
      expect(result.failureReason, AuthFailureReason.invalidEmail);
      expect(called, isFalse);
    });

    test('normalizes email and sends OTP successfully', () async {
      String? sentEmail;
      supabaseAuth.onSendOtp = (email) async => sentEmail = email;

      final result = await service.sendEmailOtp('  User@Example.COM ');

      expect(result.isSuccess, isTrue);
      expect(sentEmail, 'user@example.com');
      expect(service.status, AuthStatus.unauthenticated);
    });

    test('rejects malformed OTP code before calling Supabase', () async {
      var called = false;
      supabaseAuth.onVerifyOtp = (_, _) async {
        called = true;
        return sampleUser;
      };

      final result = await service.verifyEmailOtp(
        email: 'user@example.com',
        token: '12a',
      );

      expect(result.isSuccess, isFalse);
      expect(result.failureReason, AuthFailureReason.invalidCode);
      expect(called, isFalse);
    });

    test('maps expired, invalid, and rate-limited OTP errors', () async {
      supabaseAuth.onVerifyOtp = (_, _) async {
        throw const AuthException('Token has expired or is invalid');
      };
      final expired = await service.verifyEmailOtp(
        email: 'user@example.com',
        token: '123456',
      );
      expect(expired.failureReason, AuthFailureReason.expiredCode);

      supabaseAuth.onVerifyOtp = (_, _) async {
        throw const AuthException('Invalid OTP token');
      };
      final invalid = await service.verifyEmailOtp(
        email: 'user@example.com',
        token: '123456',
      );
      expect(invalid.failureReason, AuthFailureReason.invalidCode);

      supabaseAuth.onSendOtp = (_) async {
        throw const AuthException(
          'Email rate limit exceeded',
          statusCode: '429',
        );
      };
      final limited = await service.sendEmailOtp('user@example.com');
      expect(limited.failureReason, AuthFailureReason.rateLimited);
    });

    test('handles network failure during OTP send and verify', () async {
      supabaseAuth.onSendOtp = (_) async {
        throw const SocketException('Offline');
      };
      final sendResult = await service.sendEmailOtp('user@example.com');
      expect(sendResult.failureReason, AuthFailureReason.network);

      supabaseAuth.onVerifyOtp = (_, _) async {
        throw const SocketException('Offline');
      };
      final verifyResult = await service.verifyEmailOtp(
        email: 'user@example.com',
        token: '123456',
      );
      expect(verifyResult.failureReason, AuthFailureReason.network);
    });

    test(
      'Google first then Email OTP with same verified email resolves to same user id',
      () async {
        final identityMap = <String, NiyataUser>{};
        NiyataUser resolve(String email, String preferredId) =>
            identityMap.putIfAbsent(
              email,
              () => NiyataUser(id: preferredId, email: email),
            );

        googleProvider.onSignIn = (_) async =>
            const GoogleAuthCredentials(idToken: 'google-token');
        supabaseAuth.onSignIn = (_, _) async =>
            resolve('same@example.com', 'uid-original');
        supabaseAuth.onVerifyOtp = (email, _) async =>
            resolve(email, 'uid-should-not-replace');

        final googleResult = await service.signInWithGoogle();
        expect(googleResult.user?.id, 'uid-original');

        await service.signOut();

        final otpResult = await service.verifyEmailOtp(
          email: 'same@example.com',
          token: '654321',
        );
        expect(otpResult.isSuccess, isTrue);
        expect(otpResult.user?.id, 'uid-original');
      },
    );

    test(
      'Email OTP first then Google with same verified email resolves to same user id',
      () async {
        final identityMap = <String, NiyataUser>{};
        NiyataUser resolve(String email, String preferredId) =>
            identityMap.putIfAbsent(
              email,
              () => NiyataUser(id: preferredId, email: email),
            );

        supabaseAuth.onVerifyOtp = (email, _) async =>
            resolve(email, 'uid-otp-first');
        googleProvider.onSignIn = (_) async =>
            const GoogleAuthCredentials(idToken: 'google-token');
        supabaseAuth.onSignIn = (_, _) async =>
            resolve('same@example.com', 'uid-google-second');

        final otpResult = await service.verifyEmailOtp(
          email: 'same@example.com',
          token: '112233',
        );
        expect(otpResult.user?.id, 'uid-otp-first');

        await service.signOut();

        final googleResult = await service.signInWithGoogle();
        expect(googleResult.isSuccess, isTrue);
        expect(googleResult.user?.id, 'uid-otp-first');
      },
    );

    test('different email resolves to separate account id', () async {
      supabaseAuth.onVerifyOtp = (email, _) async => NiyataUser(
        id: email == 'a@example.com' ? 'uid-a' : 'uid-b',
        email: email,
      );

      final first = await service.verifyEmailOtp(
        email: 'a@example.com',
        token: '123456',
      );
      await service.signOut();
      final second = await service.verifyEmailOtp(
        email: 'b@example.com',
        token: '123456',
      );

      expect(first.user?.id, 'uid-a');
      expect(second.user?.id, 'uid-b');
      expect(first.user?.id, isNot(second.user?.id));
    });

    test(
      'conflicting identity error leaves existing session untouched',
      () async {
        supabaseAuth.user = sampleUser;
        service.restoreSession();

        supabaseAuth.onVerifyOtp = (_, _) async {
          throw const AuthException('Identity already linked to another user');
        };

        final result = await service.verifyEmailOtp(
          email: 'conflict@example.com',
          token: '123456',
        );

        expect(result.isSuccess, isFalse);
        expect(result.failureReason, AuthFailureReason.provider);
        expect(service.isAuthenticated, isTrue);
        expect(service.currentUser?.id, sampleUser.id);
      },
    );
  });
}

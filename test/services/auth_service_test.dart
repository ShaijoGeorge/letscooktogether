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
}

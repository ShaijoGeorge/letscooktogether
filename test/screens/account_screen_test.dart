import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:niyata/app/app_config.dart';
import 'package:niyata/screens/account_screen.dart';
import 'package:niyata/screens/email_otp_screen.dart';
import 'package:niyata/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeGoogleProvider implements GoogleIdentityProvider {
  Future<GoogleAuthCredentials?> Function()? onSignIn;
  bool signedOut = false;

  @override
  Future<GoogleAuthCredentials?> signIn({required String serverClientId}) {
    final handler = onSignIn;
    if (handler == null) return Future.value(null);
    return handler();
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
  Future<NiyataUser?> Function()? onGoogleSignIn;
  bool signedOut = false;

  @override
  NiyataUser? get currentUser => user;

  @override
  Stream<NiyataUser?> get onAuthStateChanged => _controller.stream;

  @override
  Future<NiyataUser?> signInWithGoogleIdToken({
    required String idToken,
    String? accessToken,
  }) async {
    final handler = onGoogleSignIn;
    if (handler == null) return null;
    user = await handler();
    return user;
  }

  @override
  Future<void> sendEmailOtp({required String email}) async {}

  @override
  Future<NiyataUser?> verifyEmailOtp({
    required String email,
    required String token,
  }) async => null;

  @override
  Future<void> signOut() async {
    signedOut = true;
    user = null;
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  const config = AppConfig(
    supabaseUrl: 'https://example.supabase.co',
    supabaseAnonKey: 'anon-key',
    googleWebClientId: 'web-client-id.apps.googleusercontent.com',
  );
  const user = NiyataUser(
    id: 'uid-1',
    email: 'owner@example.com',
    displayName: 'Niyata User',
  );

  testWidgets('AccountScreen handles Google sign-in, cancellation, and error', (
    WidgetTester tester,
  ) async {
    final google = _FakeGoogleProvider();
    final supabase = _FakeSupabaseAuth();
    final authService = AuthService(
      config: config,
      googleProvider: google,
      supabaseAuth: supabase,
    );
    addTearDown(() async {
      authService.dispose();
      await supabase.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(home: AccountScreen(authService: authService)),
    );

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Email'), findsOneWidget);

    // Cancellation should not surface an error banner.
    google.onSignIn = () async => null;
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.text('Sign-in was cancelled.'), findsNothing);

    // Provider error should be shown.
    google.onSignIn = () async =>
        const GoogleAuthCredentials(idToken: 'token-1');
    supabase.onGoogleSignIn = () async {
      throw const AuthException('Provider unavailable');
    };
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.text('Provider unavailable'), findsOneWidget);

    // Successful sign-in shows account view.
    supabase.onGoogleSignIn = () async => user;
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.text('Niyata User'), findsOneWidget);
    expect(find.text('owner@example.com'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets(
    'AccountScreen opens EmailOtpScreen, deletion info, and signs out',
    (WidgetTester tester) async {
      final google = _FakeGoogleProvider();
      final supabase = _FakeSupabaseAuth()..user = user;
      final authService = AuthService(
        config: config,
        googleProvider: google,
        supabaseAuth: supabase,
      );
      addTearDown(() async {
        authService.dispose();
        await supabase.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(home: AccountScreen(authService: authService)),
      );

      // Account deletion dialog shows info without signing out.
      await tester.tap(find.text('Request account deletion'));
      await tester.pumpAndSettle();
      expect(find.text('Account deletion'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(authService.isAuthenticated, isTrue);

      // Sign out confirmation returns to signed-out view.
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();
      expect(supabase.signedOut, isTrue);
      expect(find.text('Continue with Google'), findsOneWidget);

      // Continue with Email navigates to EmailOtpScreen.
      await tester.tap(find.text('Continue with Email'));
      await tester.pumpAndSettle();
      expect(find.byType(EmailOtpScreen), findsOneWidget);
    },
  );
}

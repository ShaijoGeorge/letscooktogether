import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:niyata/app/app_config.dart';
import 'package:niyata/screens/email_otp_screen.dart';
import 'package:niyata/services/auth_service.dart';

class _NoopGoogleProvider implements GoogleIdentityProvider {
  @override
  Future<GoogleAuthCredentials?> signIn({
    required String serverClientId,
  }) async => null;

  @override
  Future<void> signOut() async {}
}

class _FakeOtpSupabaseAuth implements SupabaseAuthAdapter {
  final StreamController<NiyataUser?> _controller =
      StreamController<NiyataUser?>.broadcast();
  NiyataUser? user;
  int sendCount = 0;
  String? lastEmail;
  String? lastToken;

  @override
  NiyataUser? get currentUser => user;

  @override
  Stream<NiyataUser?> get onAuthStateChanged => _controller.stream;

  @override
  Future<NiyataUser?> signInWithGoogleIdToken({
    required String idToken,
    String? accessToken,
  }) async => null;

  @override
  Future<void> sendEmailOtp({required String email}) async {
    sendCount += 1;
    lastEmail = email;
  }

  @override
  Future<NiyataUser?> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    lastEmail = email;
    lastToken = token;
    user = NiyataUser(id: 'otp-user-1', email: email);
    return user;
  }

  @override
  Future<void> signOut() async {
    user = null;
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  testWidgets('EmailOtpScreen sends OTP, allows resend, and verifies code', (
    WidgetTester tester,
  ) async {
    final supabase = _FakeOtpSupabaseAuth();
    final authService = AuthService(
      config: const AppConfig(
        supabaseUrl: 'https://example.supabase.co',
        supabaseAnonKey: 'anon-key',
      ),
      googleProvider: _NoopGoogleProvider(),
      supabaseAuth: supabase,
    );
    addTearDown(() async {
      authService.dispose();
      await supabase.dispose();
    });

    NiyataUser? authenticatedUser;
    await tester.pumpWidget(
      MaterialApp(
        home: EmailOtpScreen(
          authService: authService,
          resendCooldown: Duration.zero,
          onAuthenticated: (user) => authenticatedUser = user,
        ),
      ),
    );

    expect(find.text('Sign in via email'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'bad-email');
    await tester.tap(find.text('Send code'));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(supabase.sendCount, 0);

    await tester.enterText(find.byType(TextField), 'user@example.com');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();

    expect(supabase.sendCount, 1);
    expect(supabase.lastEmail, 'user@example.com');
    expect(find.text('Enter verification code'), findsOneWidget);

    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(supabase.sendCount, 2);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Verify code'));
    await tester.pumpAndSettle();

    expect(supabase.lastToken, '123456');
    expect(authenticatedUser?.id, 'otp-user-1');
    expect(authenticatedUser?.email, 'user@example.com');
  });
}

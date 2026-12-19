import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../services/auth_service.dart';

/// Passwordless email OTP sign-in screen (email entry and code verification).
class EmailOtpScreen extends StatefulWidget {
  final AuthService authService;
  final ValueChanged<NiyataUser>? onAuthenticated;
  final Duration resendCooldown;

  const EmailOtpScreen({
    super.key,
    required this.authService,
    this.onAuthenticated,
    this.resendCooldown = const Duration(seconds: 60),
  });

  @override
  State<EmailOtpScreen> createState() => _EmailOtpScreenState();
}

class _EmailOtpScreenState extends State<EmailOtpScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  bool _codeSent = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _statusMessage;
  String _submittedEmail = '';

  Timer? _cooldownTimer;
  int _resendSecondsRemaining = 0;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _cooldownTimer?.cancel();
    final totalSeconds = widget.resendCooldown.inSeconds;
    setState(() {
      _resendSecondsRemaining = totalSeconds;
    });
    if (totalSeconds <= 0) return;

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSecondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _resendSecondsRemaining = 0;
        });
      } else {
        setState(() {
          _resendSecondsRemaining -= 1;
        });
      }
    });
  }

  Future<void> _sendCode({bool isResend = false}) async {
    final email = isResend ? _submittedEmail : _emailController.text.trim();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusMessage = null;
    });

    final result = await widget.authService.sendEmailOtp(email);
    if (!mounted) return;

    if (result.isSuccess) {
      setState(() {
        _isSubmitting = false;
        _codeSent = true;
        _submittedEmail = email.toLowerCase();
        _statusMessage = isResend
            ? 'A new verification code was sent.'
            : 'Check your email for the verification code.';
      });
      _startResendCooldown();
    } else {
      setState(() {
        _isSubmitting = false;
        _errorMessage = result.message ?? 'Could not send verification code.';
      });
    }
  }

  Future<void> _verifyCode() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusMessage = null;
    });

    final result = await widget.authService.verifyEmailOtp(
      email: _submittedEmail,
      token: _codeController.text,
    );
    if (!mounted) return;

    if (result.isSuccess && result.user != null) {
      setState(() {
        _isSubmitting = false;
      });
      if (widget.onAuthenticated != null) {
        widget.onAuthenticated!(result.user!);
      } else {
        Navigator.of(context).pop(result.user);
      }
    } else {
      setState(() {
        _isSubmitting = false;
        _errorMessage = result.message ?? 'Invalid verification code.';
      });
    }
  }

  void _changeEmail() {
    _cooldownTimer?.cancel();
    _codeController.clear();
    setState(() {
      _codeSent = false;
      _resendSecondsRemaining = 0;
      _errorMessage = null;
      _statusMessage = null;
    });
  }

  InputDecoration _inputDecoration({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: AppTheme.subtleText),
      hintStyle: const TextStyle(color: AppTheme.mutedText),
      filled: true,
      fillColor: AppTheme.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.surfaceBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primaryText),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        foregroundColor: AppTheme.primaryText,
        title: const Text('Continue with Email'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _codeSent ? 'Enter verification code' : 'Sign in via email',
                    style: const TextStyle(
                      color: AppTheme.primaryText,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _codeSent
                        ? 'We sent a one-time code to $_submittedEmail.'
                        : 'We will email you a one-time verification code. No password required.',
                    style: const TextStyle(
                      color: AppTheme.secondaryText,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (!_codeSent) ...[
                    TextField(
                      controller: _emailController,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendCode(),
                      style: const TextStyle(color: AppTheme.primaryText),
                      decoration: _inputDecoration(
                        label: 'Email address',
                        hint: 'you@example.com',
                      ),
                    ),
                  ] else ...[
                    TextField(
                      controller: _codeController,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      maxLength: 8,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onSubmitted: (_) => _verifyCode(),
                      style: const TextStyle(
                        color: AppTheme.primaryText,
                        fontSize: 20,
                        letterSpacing: 4,
                      ),
                      decoration: _inputDecoration(
                        label: 'Verification code',
                        hint: '123456',
                      ).copyWith(counterText: ''),
                    ),
                  ],
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  if (_statusMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _statusMessage!,
                      style: const TextStyle(
                        color: AppTheme.secondaryText,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _isSubmitting
                        ? null
                        : (_codeSent ? _verifyCode : _sendCode),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryText,
                      foregroundColor: AppTheme.background,
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.background,
                            ),
                          )
                        : Text(
                            _codeSent ? 'Verify code' : 'Send code',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                  if (_codeSent) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: _isSubmitting ? null : _changeEmail,
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.subtleText,
                          ),
                          child: const Text('Change email'),
                        ),
                        TextButton(
                          onPressed:
                              (_isSubmitting || _resendSecondsRemaining > 0)
                              ? null
                              : () => _sendCode(isResend: true),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.primaryText,
                          ),
                          child: Text(
                            _resendSecondsRemaining > 0
                                ? 'Resend in ${_resendSecondsRemaining}s'
                                : 'Resend code',
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

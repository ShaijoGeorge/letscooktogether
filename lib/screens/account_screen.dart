import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../services/auth_service.dart';
import 'email_otp_screen.dart';

/// Optional account and sign-in screen for managing Niyata identity.
///
/// Ordinary clock and focus timer usage never requires signing in.
class AccountScreen extends StatefulWidget {
  final AuthService? authService;

  const AccountScreen({super.key, this.authService});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final AuthService _authService;
  late final bool _ownsAuthService;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    _ownsAuthService = widget.authService == null;
    _authService = widget.authService ?? AuthService();
    _authService.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    _authService.removeListener(_onAuthChanged);
    if (_ownsAuthService) {
      _authService.dispose();
    }
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _continueWithGoogle() async {
    setState(() {
      _errorMessage = null;
      _infoMessage = null;
    });

    final result = await _authService.signInWithGoogle();
    if (!mounted) return;

    if (result.isSuccess) {
      setState(() {
        _infoMessage = 'Signed in.';
      });
    } else if (!result.isCancelled) {
      setState(() {
        _errorMessage = result.message ?? 'Unable to sign in with Google.';
      });
    }
  }

  Future<void> _continueWithEmail() async {
    setState(() {
      _errorMessage = null;
      _infoMessage = null;
    });

    final user = await Navigator.of(context).push<NiyataUser?>(
      MaterialPageRoute(
        builder: (_) => EmailOtpScreen(authService: _authService),
      ),
    );
    if (!mounted || user == null) return;

    setState(() {
      _infoMessage = 'Signed in.';
    });
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text(
          'Sign out?',
          style: TextStyle(color: AppTheme.primaryText),
        ),
        content: const Text(
          'You can keep using Niyata clock and timer features without an account.',
          style: TextStyle(color: AppTheme.secondaryText, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryText,
              foregroundColor: AppTheme.background,
            ),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (shouldSignOut != true || !mounted) return;

    setState(() {
      _errorMessage = null;
      _infoMessage = null;
    });
    await _authService.signOut();
  }

  Future<void> _showDeleteAccountInfo() async {
    final email = _authService.currentUser?.email ?? 'your account email';
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text(
          'Account deletion',
          style: TextStyle(color: AppTheme.primaryText),
        ),
        content: Text(
          'Account deletion removes your profile and unlinks active installations associated with $email.\n\n'
          'To protect purchase ownership and recovery, verified transaction records are handled separately and are not silently discarded.\n\n'
          'Self-service deletion is not yet enabled on the server. Contact support with your account email to request removal.',
          style: const TextStyle(color: AppTheme.secondaryText, height: 1.4),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryText,
              foregroundColor: AppTheme.background,
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildSignedOutView() {
    final isLoading = _authService.isLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.account_circle_outlined,
          size: 56,
          color: AppTheme.secondaryText,
        ),
        const SizedBox(height: 16),
        const Text(
          'Optional Niyata Account',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.primaryText,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Sign in only if you want to manage or restore account-linked Plus access. The clock and focus timer always work without signing in.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.secondaryText,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: isLoading ? null : _continueWithGoogle,
          icon: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.background,
                  ),
                )
              : const Icon(Icons.login, size: 20),
          label: const Text(
            'Continue with Google',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primaryText,
            foregroundColor: AppTheme.background,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: isLoading ? null : _continueWithEmail,
          icon: const Icon(Icons.mail_outline, size: 20),
          label: const Text(
            'Continue with Email',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryText,
            side: const BorderSide(color: AppTheme.surfaceBorder),
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.redAccent, fontSize: 13),
          ),
        ],
        if (_infoMessage != null) ...[
          const SizedBox(height: 16),
          Text(
            _infoMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.secondaryText, fontSize: 13),
          ),
        ],
      ],
    );
  }

  Widget _buildSignedInView(NiyataUser user) {
    final isLoading = _authService.isLoading;
    final displayName = user.displayName?.trim();
    final hasName = displayName != null && displayName.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.surfaceBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: AppTheme.primaryText,
                size: 28,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasName ? displayName : 'Signed in',
                      style: const TextStyle(
                        color: AppTheme.primaryText,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email ?? user.id,
                      style: const TextStyle(
                        color: AppTheme.subtleText,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Your account is used only for identity and future Plus access recovery. Signing in does not automatically unlock Plus.',
          style: TextStyle(
            color: AppTheme.mutedText,
            fontSize: 12,
            height: 1.45,
          ),
        ),
        if (_infoMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _infoMessage!,
            style: const TextStyle(color: AppTheme.secondaryText, fontSize: 13),
          ),
        ],
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            style: const TextStyle(color: Colors.redAccent, fontSize: 13),
          ),
        ],
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: isLoading ? null : _confirmSignOut,
          icon: const Icon(Icons.logout, size: 20),
          label: const Text(
            'Sign out',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryText,
            side: const BorderSide(color: AppTheme.surfaceBorder),
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: isLoading ? null : _showDeleteAccountInfo,
          style: TextButton.styleFrom(foregroundColor: AppTheme.subtleText),
          child: const Text('Request account deletion'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        foregroundColor: AppTheme.primaryText,
        title: const Text('Account'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: user == null
                  ? _buildSignedOutView()
                  : _buildSignedInView(user),
            ),
          ),
        ),
      ),
    );
  }
}

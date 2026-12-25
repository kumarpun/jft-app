import 'package:flutter/material.dart';
import '../state/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'forgot_password_screen.dart';

/// Token from an emailed reset link, or null if [route] is not one. Accepts the full URL
/// (cold start) and the bare path Flutter passes when the app is already running.
String? resetTokenFromRoute(String? route) {
  final uri = Uri.tryParse(route ?? '');
  if (uri == null || uri.path != '/reset-password') return null;
  return uri.queryParameters['token'] ?? '';
}

/// Opened from the emailed reset link; sets a new password using the link's one-time token.
class ResetPasswordScreen extends StatefulWidget {
  final AuthController auth;
  final String token;
  const ResetPasswordScreen({super.key, required this.auth, required this.token});
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _new = TextEditingController(), _confirm = TextEditingController();
  bool _busy = false, _hide = true;

  @override
  void dispose() {
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_new.text.length < 6) return toast(context, 'Password must be at least 6 characters', error: true);
    if (_new.text != _confirm.text) return toast(context, 'Passwords do not match', error: true);
    setState(() => _busy = true);
    try {
      await widget.auth.resetPassword(widget.token, _new.text);
      if (!mounted) return;
      toast(context, 'Password updated. Sign in with your new password.');
      Navigator.popUntil(context, (r) => r.isFirst);
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final valid = widget.token.isNotEmpty;
    final toggle = IconButton(
        icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
        color: context.pal.muted,
        onPressed: () => setState(() => _hide = !_hide));
    return AuthPage(
      back: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FadeSlide(child: BrandLogo(size: 64)),
        const SizedBox(height: 28),
        Text('Set new password', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: context.pal.text)),
        const SizedBox(height: 10),
        Text(valid ? 'Use at least 6 characters. All devices will be signed out.' : 'This reset link is invalid. Request a new one.',
            style: TextStyle(color: context.pal.muted, fontSize: 14, height: 1.4)),
        const SizedBox(height: 28),
        if (valid) ...[
          AuthField(controller: _new, label: 'New password', icon: Icons.lock_outline_rounded, obscure: _hide, suffix: toggle, autofillHints: const [AutofillHints.newPassword]),
          const SizedBox(height: 16),
          AuthField(controller: _confirm, label: 'Confirm new password', icon: Icons.lock_outline_rounded, obscure: _hide, autofillHints: const [AutofillHints.newPassword]),
          const SizedBox(height: 32),
          Align(alignment: Alignment.centerRight, child: AuthPillButton(label: 'Update password', icon: Icons.check_rounded, busy: _busy, onPressed: _busy ? null : _submit)),
          const SizedBox(height: 20),
        ],
        TextButton(
          onPressed: _busy
              ? null
              : () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ForgotPasswordScreen(auth: widget.auth))),
          child: Text('Request a new link', style: TextStyle(color: primary, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

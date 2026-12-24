import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/scout_theme.dart';
import '../../data/providers.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      context.go(appStore.isOnboarded ? '/discover' : '/onboarding');
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign in. Check your connection and try again.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _loading = true);
    try {
      // For web, use the configured redirect URL from Supabase dashboard.
      // For mobile, use the custom scheme.
      final redirectTo = Uri.base.toString().startsWith('http')
          ? null // Web: use configured redirect in Supabase dashboard
          : 'io.supabase.remotescout://login-callback/';
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectTo,
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start Google sign-in.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email first.')),
      );
      return;
    }
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent.')),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ScoutColors.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => context.pop(),
                style: IconButton.styleFrom(backgroundColor: colors.card, side: BorderSide(color: colors.outlineVariant)),
                icon: const Icon(Icons.chevron_left),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 160,
              height: 160,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(ScoutRadius.xl)),
              child: ClipRRect(borderRadius: BorderRadius.circular(ScoutRadius.xl), child: Image.asset('assets/illustrations/newsletter.jpeg', fit: BoxFit.cover)),
            ),
            const SizedBox(height: 24),
            Text('Welcome back', style: text.headlineMedium),
            const SizedBox(height: 4),
            Text('Sign in to see your jobs.', style: text.bodyMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 24),
            Text('Email', style: text.labelMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 4),
            TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'you@example.com')),
            const SizedBox(height: 16),
            Text('Password', style: text.labelMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 4),
            TextField(
              controller: _password,
              obscureText: _obscure,
              decoration: InputDecoration(
                hintText: 'Your password',
                suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure), icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)),
              ),
            ),
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _resetPassword, child: const Text('Forgot password?'))),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _loading ? null : _signInWithGoogle,
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: const StadiumBorder()),
              icon: const Icon(Icons.g_mobiledata),
              label: const Text('Continue with Google'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                onPressed: _loading ? null : _signIn,
                style: FilledButton.styleFrom(backgroundColor: colors.primary, foregroundColor: colors.onPrimary, shape: const StadiumBorder(), padding: const EdgeInsets.only(left: 24, right: 8)),
                child: Row(children: [
                  Expanded(child: Text(_loading ? 'Signing in...' : 'Sign in')),
                  Container(width: 40, height: 40, decoration: BoxDecoration(color: colors.card, shape: BoxShape.circle), child: _loading ? Padding(padding: const EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2, color: colors.primary)) : Icon(Icons.arrow_forward, size: 18, color: colors.primary)),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('New here? ', style: text.bodyMedium?.copyWith(color: colors.muted)),
              GestureDetector(onTap: () => context.push('/sign-up'), child: Text('Create an account', style: text.labelLarge?.copyWith(decoration: TextDecoration.underline))),
            ]),
          ],
        ),
      ),
    );
  }
}

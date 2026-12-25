import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/ui/scout_ui.dart';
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
              child: ScoutIconButton(
                icon: Icons.chevron_left,
                onPressed: () => context.pop(),
                tooltip: 'Back',
                size: 40,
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
            ScoutInput(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              hint: 'you@example.com',
            ),
            const SizedBox(height: 16),
            Text('Password', style: text.labelMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 4),
            ScoutInput(
              controller: _password,
              obscureText: _obscure,
              hint: 'Your password',
              suffix: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _resetPassword, child: const Text('Forgot password?'))),
            const SizedBox(height: 24),
            ScoutButton(
              label: _loading ? 'Signing in…' : 'Sign in',
              trailingIcon: _loading ? null : Icons.arrow_forward,
              variant: ScoutButtonVariant.primary,
              onPressed: _loading ? null : _signIn,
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

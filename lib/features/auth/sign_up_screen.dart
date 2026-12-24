import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/scout_theme.dart';
import '../../data/providers.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signUpWithGoogle() async {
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

  Future<void> _signUp() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter your name.')));
      return;
    }
    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.signUp(
        email: _email.text.trim(),
        password: _password.text,
        data: {'full_name': _name.text.trim()},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created. Check your email if confirmation is required.')),
      );
      context.go(appStore.isOnboarded ? '/discover' : '/onboarding');
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create your account. Check your connection and try again.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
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
            Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: () => context.pop(), style: IconButton.styleFrom(backgroundColor: colors.card, side: BorderSide(color: colors.outlineVariant)), icon: const Icon(Icons.chevron_left))),
            const SizedBox(height: 24),
            Container(width: 160, height: 160, alignment: Alignment.center, decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(ScoutRadius.xl)), child: ClipRRect(borderRadius: BorderRadius.circular(ScoutRadius.xl), child: Image.asset('assets/illustrations/workspace.jpeg', fit: BoxFit.cover))),
            const SizedBox(height: 24),
            Text('Create account', style: text.headlineMedium),
            const SizedBox(height: 4),
            Text('Set up your RemoteScout profile.', style: text.bodyMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 24),
            Text('Name', style: text.labelMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 4),
            TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'Your name')),
            const SizedBox(height: 16),
            Text('Email', style: text.labelMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 4),
            TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'you@example.com')),
            const SizedBox(height: 16),
            Text('Password', style: text.labelMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 4),
            TextField(controller: _password, obscureText: _obscure, decoration: InputDecoration(hintText: 'At least 6 characters', suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure), icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _loading ? null : _signUpWithGoogle,
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: const StadiumBorder()),
              icon: const Icon(Icons.g_mobiledata),
              label: const Text('Continue with Google'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(onPressed: _loading ? null : _signUp, style: FilledButton.styleFrom(backgroundColor: colors.primary, foregroundColor: colors.onPrimary, shape: const StadiumBorder(), padding: const EdgeInsets.only(left: 24, right: 8)), child: Row(children: [
                Expanded(child: Text(_loading ? 'Creating...' : 'Create account')),
                Container(width: 40, height: 40, decoration: BoxDecoration(color: colors.card, shape: BoxShape.circle), child: _loading ? Padding(padding: const EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2, color: colors.primary)) : Icon(Icons.arrow_forward, size: 18, color: colors.primary)),
              ])),
            ),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('Already have an account? ', style: text.bodyMedium?.copyWith(color: colors.muted)),
              GestureDetector(onTap: () => context.go('/sign-in'), child: Text('Sign in', style: text.labelLarge?.copyWith(decoration: TextDecoration.underline))),
            ]),
          ],
        ),
      ),
    );
  }
}

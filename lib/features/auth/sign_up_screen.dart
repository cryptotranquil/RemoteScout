import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/ui/scout_ui.dart';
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
            Container(width: 160, height: 160, alignment: Alignment.center, decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(ScoutRadius.xl)), child: ClipRRect(borderRadius: BorderRadius.circular(ScoutRadius.xl), child: Image.asset('assets/illustrations/workspace.jpeg', fit: BoxFit.cover))),
            const SizedBox(height: 24),
            Text('Create account', style: text.headlineMedium),
            const SizedBox(height: 4),
            Text('Set up your RemoteScout profile.', style: text.bodyMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 24),
            Text('Name', style: text.labelMedium?.copyWith(color: colors.muted)),
            const SizedBox(height: 4),
            ScoutInput(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              hint: 'Your name',
            ),
            const SizedBox(height: 16),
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
              hint: 'At least 6 characters',
              suffix: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            const SizedBox(height: 24),
            ScoutButton(
              label: _loading ? 'Creating…' : 'Create account',
              trailingIcon: _loading ? null : Icons.arrow_forward,
              variant: ScoutButtonVariant.primary,
              onPressed: _loading ? null : _signUp,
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

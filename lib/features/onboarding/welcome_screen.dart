import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/scout_theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ScoutColors.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(minHeight: constraints.maxHeight - 64),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(height: constraints.maxHeight * 0.18),
                  Column(
                    children: [
                      SizedBox(
                        width: 240,
                        height: 240,
                        child: Image.asset(
                          'assets/illustrations/workspace.jpeg',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Welcome to RemoteScout',
                        textAlign: TextAlign.center,
                        style: text.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'We look out for remote jobs that fit your skills.',
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(color: colors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: FilledButton(
                          onPressed: () => context.push('/onboarding'),
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.primary,
                            foregroundColor: colors.onPrimary,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.only(left: 24, right: 8),
                          ),
                          child: Row(
                            children: [
                              const Expanded(child: Text('Get started')),
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                    color: colors.card, shape: BoxShape.circle),
                                child: Icon(Icons.arrow_forward,
                                    size: 18, color: colors.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No account required',
                        style: text.bodyMedium?.copyWith(color: colors.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

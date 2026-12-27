import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_shell.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_cubit.dart';
import '../auth/login_register_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final restore = context.read<AuthCubit>().restoreSession();
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    final loggedIn = await restore;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            loggedIn ? const AppShell() : const LoginRegisterPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, v, child) => Opacity(
                  opacity: v,
                  child: Transform.scale(scale: 0.85 + 0.15 * v, child: child),
                ),
                child: const ShieldLogo(size: 110),
              ),
              const SizedBox(height: 24),
              RichText(
                text: const TextSpan(
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                  children: [
                    TextSpan(
                      text: 'CyberGuard ',
                      style: TextStyle(color: AppColors.textPrimary),
                    ),
                    TextSpan(
                      text: 'AI',
                      style: TextStyle(color: AppColors.cyan),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Smart Security. Stronger Tomorrow.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const Spacer(flex: 3),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.cyan,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Initializing...',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Enter your email and password');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authProvider.notifier).login(email, password);
      // router redirect handles navigation via authListenable
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundAlt,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 26, 28, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BackButton(onTap: () => context.go('/welcome')),
              const SizedBox(height: 26),
              const Text(
                'Welcome back',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6),
              ),
              const SizedBox(height: 6),
              const Text('Log in to continue your training.', style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
              const SizedBox(height: 28),
              _InputField(label: 'Email', controller: _emailCtrl, keyboard: TextInputType.emailAddress),
              const SizedBox(height: 12),
              _InputField(label: 'Password', controller: _passCtrl, obscure: true),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(fontSize: 14, color: AppColors.red)),
              ],
              const SizedBox(height: 22),
              _LoginButton(loading: _loading, onTap: _login),
              const SizedBox(height: 22),
              _Divider(),
              const SizedBox(height: 14),
              _SocialButton(label: 'Continue with Apple', dark: true, onTap: () {}),
              const SizedBox(height: 10),
              _SocialButton(label: 'Continue with Google', dark: false, onTap: () {}),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('No account? ', style: TextStyle(fontSize: 15, color: Colors.black.withOpacity(0.6))),
                  GestureDetector(
                    onTap: () => context.go('/onboard'),
                    child: const Text('Sign up', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.primary)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType keyboard;
  const _InputField({required this.label, required this.controller, this.obscure = false, this.keyboard = TextInputType.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardSm),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 3),
          TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboard,
            style: const TextStyle(fontSize: 17, color: AppColors.textPrimary),
            decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.zero, border: InputBorder.none),
          ),
        ],
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;
  const _LoginButton({required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: loading ? AppColors.primary.withOpacity(0.6) : AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.button),
          boxShadow: const [BoxShadow(color: AppColors.primaryShadow, blurRadius: 24, offset: Offset(0, 10))],
        ),
        alignment: Alignment.center,
        child: loading
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
            : const Text('Log in', style: AppTextStyles.button),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: Colors.black.withOpacity(0.12))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('or', style: TextStyle(fontSize: 13, color: Colors.black.withOpacity(0.4))),
        ),
        Expanded(child: Container(height: 1, color: Colors.black.withOpacity(0.12))),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final bool dark;
  final VoidCallback onTap;
  const _SocialButton({required this.label, required this.dark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: dark ? AppColors.dark : Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.cardSm),
          border: dark ? null : Border.all(color: Colors.black.withOpacity(0.14)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: dark ? Colors.white : AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 3, offset: const Offset(0, 1))],
        ),
        child: const Icon(Icons.chevron_left_rounded, size: 26, color: AppColors.textPrimary),
      ),
    );
  }
}

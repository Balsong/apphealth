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
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.backgroundAlt,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 26, 28, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BackButton(onTap: () => context.go('/welcome'), isDark: isDark),
              const SizedBox(height: 26),
              Text(
                'Welcome back',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                'Log in to continue your training.',
                style: TextStyle(fontSize: 16, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
              ),
              const SizedBox(height: 28),
              _InputField(label: 'Email', controller: _emailCtrl, keyboard: TextInputType.emailAddress, isDark: isDark),
              const SizedBox(height: 12),
              _InputField(label: 'Password', controller: _passCtrl, obscure: true, isDark: isDark),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(fontSize: 14, color: AppColors.red)),
              ],
              const SizedBox(height: 22),
              _LoginButton(loading: _loading, onTap: _login),
              const SizedBox(height: 22),
              _Divider(isDark: isDark),
              const SizedBox(height: 14),
              _SocialButton(label: 'Continue with Apple', appleStyle: true, isDark: isDark, onTap: () {}),
              const SizedBox(height: 10),
              _SocialButton(label: 'Continue with Google', appleStyle: false, isDark: isDark, onTap: () {}),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('No account? ', style: TextStyle(fontSize: 15, color: isDark ? AppColors.darkTextSecondary : Colors.black.withOpacity(0.6))),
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
  final bool isDark;
  const _InputField({required this.label, required this.controller, this.obscure = false, this.keyboard = TextInputType.text, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.cardSm),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary)),
          const SizedBox(height: 3),
          TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboard,
            style: TextStyle(fontSize: 17, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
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
  final bool isDark;
  const _Divider({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final lineColor = isDark ? Colors.white.withOpacity(0.12) : Colors.black.withOpacity(0.12);
    final textColor = isDark ? AppColors.darkTextSecondary : Colors.black.withOpacity(0.4);
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: lineColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('or', style: TextStyle(fontSize: 13, color: textColor)),
        ),
        Expanded(child: Container(height: 1, color: lineColor)),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final bool appleStyle;
  final bool isDark;
  final VoidCallback onTap;
  const _SocialButton({required this.label, required this.appleStyle, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bg = appleStyle
        ? (isDark ? Colors.white : AppColors.dark)
        : (isDark ? AppColors.darkCard : Colors.white);
    final textColor = appleStyle
        ? (isDark ? AppColors.textPrimary : Colors.white)
        : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.cardSm),
          border: appleStyle ? null : Border.all(color: isDark ? Colors.white.withOpacity(0.14) : Colors.black.withOpacity(0.14)),
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isDark;
  const _BackButton({required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 3, offset: const Offset(0, 1))],
        ),
        child: Icon(Icons.chevron_left_rounded, size: 26, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
      ),
    );
  }
}

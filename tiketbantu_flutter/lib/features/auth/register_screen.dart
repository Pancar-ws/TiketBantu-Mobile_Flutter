import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_background.dart';
import 'auth_form_widgets.dart';
import 'auth_notifier.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nimNipController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _submittedOnce = false;

  bool get _isFormReady =>
      _nameController.text.trim().isNotEmpty &&
      _nimNipController.text.trim().isNotEmpty &&
      _emailController.text.trim().isNotEmpty &&
      _passwordController.text.length >= 6;

  @override
  void dispose() {
    _nameController.dispose();
    _nimNipController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onFieldChanged(String _) {
    ref.read(authProvider.notifier).clearError();
    setState(() {});
  }

  Future<void> _handleRegister() async {
    setState(() => _submittedOnce = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    final createdUser = await ref.read(authProvider.notifier).registerPelapor(
          name: _nameController.text,
          email: _emailController.text,
          nimNip: _nimNipController.text,
          password: _passwordController.text,
        );

    if (!mounted) return;
    if (createdUser != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Pendaftaran berhasil! Silakan masuk dengan akun Anda.',
            ),
          ),
        );
      context.go(AppRoutes.login, extra: createdUser.email);
    } else {
      final error = ref.read(authProvider).errorMessage;
      if (error != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(error),
              backgroundColor: AppColors.error,
            ),
          );
      }
    }
  }

  void _goBackToLogin() {
    ref.read(authProvider.notifier).clearError();
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 56).clamp(0, double.infinity),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const AuthHeader(
                            title: 'Daftar Akun Baru',
                            subtitle:
                                'Bergabung bersama ribuan mahasiswa dalam transparansi kampus',
                          ),
                          const SizedBox(height: 28),
                          AuthFormCard(
                            child: Form(
                              key: _formKey,
                              autovalidateMode: _submittedOnce
                                  ? AutovalidateMode.onUserInteraction
                                  : AutovalidateMode.disabled,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (authState.errorMessage != null) ...[
                                    AuthErrorBanner(
                                      message: authState.errorMessage!,
                                    ),
                                    const SizedBox(height: 18),
                                  ],
                                  AuthLabeledField(
                                    fieldKey: const Key('register_name_field'),
                                    controller: _nameController,
                                    label: 'Nama Lengkap',
                                    hintText: 'Nama lengkap',
                                    prefixIcon: Icons.person_outline_rounded,
                                    textInputAction: TextInputAction.next,
                                    enabled: !authState.isLoading,
                                    onChanged: _onFieldChanged,
                                    validator: AppValidators.requiredName,
                                  ),
                                  const SizedBox(height: 18),
                                  AuthLabeledField(
                                    fieldKey: const Key('register_nim_field'),
                                    controller: _nimNipController,
                                    label: 'Nomor Induk Mahasiswa (NIM / NIP)',
                                    hintText: 'NIM atau NIP',
                                    prefixIcon: Icons.badge_outlined,
                                    textInputAction: TextInputAction.next,
                                    enabled: !authState.isLoading,
                                    onChanged: _onFieldChanged,
                                    validator: AppValidators.requiredNimNip,
                                  ),
                                  const SizedBox(height: 18),
                                  AuthLabeledField(
                                    fieldKey: const Key('register_email_field'),
                                    controller: _emailController,
                                    label: 'Email Kampus',
                                    hintText: 'nama@unsoed.ac.id',
                                    prefixIcon: Icons.mail_outline_rounded,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    enabled: !authState.isLoading,
                                    onChanged: _onFieldChanged,
                                    validator: AppValidators.email,
                                  ),
                                  const SizedBox(height: 18),
                                  AuthLabeledPasswordField(
                                    fieldKey:
                                        const Key('register_password_field'),
                                    controller: _passwordController,
                                    label: 'Kata Sandi',
                                    hintText: 'Minimal 6 karakter',
                                    textInputAction: TextInputAction.done,
                                    enabled: !authState.isLoading,
                                    onChanged: _onFieldChanged,
                                    onSubmitted: (_) => _handleRegister(),
                                    validator: AppValidators.password,
                                  ),
                                  const SizedBox(height: 24),
                                  AuthSubmitButton(
                                    label: 'Daftar Akun',
                                    isReady: _isFormReady,
                                    isLoading: authState.isLoading,
                                    onPressed: _handleRegister,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Sudah punya akun?',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      fontSize: 14,
                                      color: const Color(0xFF334155),
                                    ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  foregroundColor: AppColors.primary,
                                  textStyle: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onPressed: authState.isLoading
                                    ? null
                                    : _goBackToLogin,
                                child: const Text('Masuk Sekarang'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

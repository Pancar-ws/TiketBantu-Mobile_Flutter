import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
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
  final _confirmPasswordController = TextEditingController();
  bool _submittedOnce = false;

  @override
  void dispose() {
    _nameController.dispose();
    _nimNipController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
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
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.base,
                  vertical: AppSpacing.base,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - (AppSpacing.base * 2),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Material(
                                color: AppColors.surface,
                                shape: const CircleBorder(
                                  side: BorderSide(color: AppColors.hairline),
                                ),
                                child: IconButton(
                                  tooltip: 'Kembali ke halaman masuk',
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  onPressed: authState.isLoading
                                      ? null
                                      : _goBackToLogin,
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Daftar Akun Pelapor',
                                      style: textTheme.headlineMedium?.copyWith(
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    Text(
                                      'Khusus mahasiswa, dosen, & civitas akademika',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.base),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(
                                AppRadius.medium,
                              ),
                              border: Border.all(color: AppColors.hairline),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Pendaftaran mandiri otomatis memiliki peran Pelapor. Akun Agen & Admin dibuat oleh Admin Sarpras.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.base),
                          GlassCard(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Form(
                              key: _formKey,
                              autovalidateMode: _submittedOnce
                                  ? AutovalidateMode.onUserInteraction
                                  : AutovalidateMode.disabled,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (authState.errorMessage != null) ...[
                                    Container(
                                      padding:
                                          const EdgeInsets.all(AppSpacing.md),
                                      decoration: BoxDecoration(
                                        color: AppColors.errorContainer,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.medium,
                                        ),
                                        border: Border.all(
                                          color: AppColors.error.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Icon(
                                            Icons.error_outline_rounded,
                                            size: 20,
                                            color: AppColors.error,
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Text(
                                              authState.errorMessage!,
                                              style: textTheme.bodyMedium
                                                  ?.copyWith(
                                                color:
                                                    AppColors.onErrorContainer,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.base),
                                  ],
                                  AppTextField(
                                    controller: _nameController,
                                    label: 'Nama Lengkap',
                                    hintText: 'Masukkan nama lengkap',
                                    textInputAction: TextInputAction.next,
                                    enabled: !authState.isLoading,
                                    prefixIcon: const Icon(
                                      Icons.person_outline_rounded,
                                      color: AppColors.inkMuted,
                                    ),
                                    onChanged: (_) => ref
                                        .read(authProvider.notifier)
                                        .clearError(),
                                    validator: AppValidators.requiredName,
                                  ),
                                  const SizedBox(height: AppSpacing.base),
                                  AppTextField(
                                    controller: _nimNipController,
                                    label: 'NIM / NIP (Opsional)',
                                    hintText: 'Contoh: H1D024001',
                                    textInputAction: TextInputAction.next,
                                    enabled: !authState.isLoading,
                                    prefixIcon: const Icon(
                                      Icons.badge_outlined,
                                      color: AppColors.inkMuted,
                                    ),
                                    validator: AppValidators.optionalNimNip,
                                  ),
                                  const SizedBox(height: AppSpacing.base),
                                  AppTextField(
                                    controller: _emailController,
                                    label: 'Email Kampus',
                                    hintText: 'nama@kampus.ac.id',
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    enabled: !authState.isLoading,
                                    prefixIcon: const Icon(
                                      Icons.email_outlined,
                                      color: AppColors.inkMuted,
                                    ),
                                    onChanged: (_) => ref
                                        .read(authProvider.notifier)
                                        .clearError(),
                                    validator: AppValidators.email,
                                  ),
                                  const SizedBox(height: AppSpacing.base),
                                  AppPasswordField(
                                    controller: _passwordController,
                                    label: 'Kata Sandi',
                                    hintText: 'Minimal 6 karakter',
                                    textInputAction: TextInputAction.next,
                                    validator: AppValidators.password,
                                  ),
                                  const SizedBox(height: AppSpacing.base),
                                  AppPasswordField(
                                    controller: _confirmPasswordController,
                                    label: 'Konfirmasi Kata Sandi',
                                    hintText: 'Ulangi kata sandi',
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _handleRegister(),
                                    validator: (value) =>
                                        AppValidators.confirmPassword(
                                      value,
                                      _passwordController.text,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xl),
                                  GradientButton(
                                    label: 'Daftar Sekarang',
                                    icon: Icons.person_add_alt_1_rounded,
                                    isLoading: authState.isLoading,
                                    onPressed: _handleRegister,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.base),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Sudah punya akun?',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  foregroundColor: AppColors.primary,
                                ),
                                onPressed: authState.isLoading
                                    ? null
                                    : _goBackToLogin,
                                child: const Text('Masuk di sini'),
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

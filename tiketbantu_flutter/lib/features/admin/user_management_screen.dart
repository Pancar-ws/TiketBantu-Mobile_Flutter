import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/role.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/models/category.dart';
import '../../domain/models/user.dart' as domain;
import '../../providers.dart';
import 'admin_notifier.dart';

enum _ManagementTab { users, categories }

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() =>
      _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  _ManagementTab _activeTab = _ManagementTab.users;

  Future<void> _openCreateUserDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final nimNipController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    var selectedRole = Role.agen;

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tambah Akun Baru'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppTextField(
                        controller: nameController,
                        label: 'Nama Lengkap',
                        validator: AppValidators.requiredName,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: nimNipController,
                        label: 'NIM / NIP (Opsional)',
                        validator: AppValidators.optionalNimNip,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: emailController,
                        label: 'Email Kampus',
                        keyboardType: TextInputType.emailAddress,
                        validator: AppValidators.email,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppPasswordField(
                        controller: passwordController,
                        label: 'Kata Sandi',
                        hintText: 'Minimal 6 karakter',
                        validator: AppValidators.password,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<Role>(
                        initialValue: selectedRole,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Peran (Role)',
                          filled: true,
                          fillColor: AppColors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.input),
                          ),
                        ),
                        items: Role.values
                            .map(
                              (role) => DropdownMenuItem<Role>(
                                value: role,
                                child: Text(role.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => selectedRole = value);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    final user =
                        await ref.read(adminProvider.notifier).createUser(
                              name: nameController.text,
                              email: emailController.text,
                              nimNip: nimNipController.text,
                              password: passwordController.text,
                              role: selectedRole,
                            );
                    if (!dialogContext.mounted) return;
                    if (user != null) {
                      Navigator.of(dialogContext).pop(true);
                    } else {
                      final err = ref.read(adminProvider).errorMessage;
                      if (err != null) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text(err),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Simpan Akun'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    nimNipController.dispose();
    emailController.dispose();
    passwordController.dispose();

    if (created == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Akun baru berhasil ditambahkan.')),
        );
    }
  }

  Future<void> _handleToggleActive(domain.User user, bool nextActive) async {
    if (!nextActive) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Nonaktifkan Akun?'),
          content: Text(
            'Akun "${user.name}" tidak akan bisa masuk ke TiketBantu sampai diaktifkan kembali. Lanjutkan?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Nonaktifkan'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final ok = await ref.read(adminProvider.notifier).toggleUserActive(
          userId: user.id,
          isActive: nextActive,
        );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              nextActive
                  ? 'Akun ${user.name} diaktifkan kembali.'
                  : 'Akun ${user.name} dinonaktifkan.',
            ),
          ),
        );
    } else {
      final err = ref.read(adminProvider).errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(err), backgroundColor: AppColors.error),
          );
      }
    }
  }

  Future<void> _openCreateCategoryDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tambah Kategori Fasilitas'),
        content: Form(
          key: formKey,
          child: AppTextField(
            controller: nameController,
            label: 'Nama Kategori',
            hintText: 'Contoh: Kebersihan & Taman',
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) return 'Nama kategori wajib diisi.';
              if (trimmed.length < 3) return 'Nama kategori minimal 3 karakter.';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final ok = await ref
                  .read(adminProvider.notifier)
                  .createCategory(nameController.text);
              if (!dialogContext.mounted) return;
              if (ok) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );

    nameController.dispose();
    if (created == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Kategori baru berhasil ditambahkan.')),
        );
    }
  }

  Future<void> _confirmSoftDeleteCategory(Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Arsipkan Kategori?'),
        content: Text(
          'Kategori "${category.name}" akan diarsipkan (soft-delete) dan tidak tampil pada pilihan buat aduan baru. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, Arsipkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref
        .read(adminProvider.notifier)
        .softDeleteCategory(category.id);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Kategori "${category.name}" diarsipkan.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final usersAsync = ref.watch(allUsersProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: 'Manajemen Akun & Kategori',
        subtitle: 'Data master pengguna & kategori kampus',
        onBackPressed: () => context.go(AppRoutes.monitoring),
      ),
      body: AppBackground(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.base,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    FilterPill(
                      label: 'Akun Pengguna',
                      icon: Icons.people_outline_rounded,
                      selected: _activeTab == _ManagementTab.users,
                      onTap: () =>
                          setState(() => _activeTab = _ManagementTab.users),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilterPill(
                      label: 'Kategori',
                      icon: Icons.category_outlined,
                      selected: _activeTab == _ManagementTab.categories,
                      onTap: () => setState(
                        () => _activeTab = _ManagementTab.categories,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: _activeTab == _ManagementTab.users
                      ? _buildUsersTab(usersAsync, session.userId)
                      : _buildCategoriesTab(categoriesAsync),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab(
    AsyncValue<List<domain.User>> usersAsync,
    int currentUserId,
  ) {
    return usersAsync.when(
      loading: () => const SkeletonLoading(itemCount: 4),
      error: (_, _) => ErrorState(
        message: 'Gagal memuat daftar pengguna.',
        onRetry: () => ref.invalidate(allUsersProvider),
      ),
      data: (users) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.base,
            AppSpacing.sm,
            AppSpacing.base,
            AppSpacing.xxl,
          ),
          children: [
            GradientButton(
              label: 'Tambah Akun (Pelapor / Agen / Admin)',
              icon: Icons.person_add_alt_1_rounded,
              onPressed: _openCreateUserDialog,
            ),
            const SizedBox(height: AppSpacing.base),
            if (users.isEmpty)
              const EmptyState(
                message: 'Belum ada pengguna terdaftar.',
                icon: Icons.people_outline_rounded,
              )
            else
              ...users.map((user) {
                final isSelf = user.id == currentUserId;
                return Padding(
                  key: ValueKey('user_${user.id}'),
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: GlassCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        InitialsAvatar(name: user.name, radius: 22),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppColors.inkMuted),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  _MiniPill(
                                    label: user.role.label,
                                    bg: AppColors.primaryContainer,
                                    fg: AppColors.onPrimaryContainer,
                                  ),
                                  _MiniPill(
                                    label:
                                        user.isActive ? 'Aktif' : 'Nonaktif',
                                    bg: user.isActive
                                        ? AppColors.statusSelesaiBg
                                        : AppColors.errorContainer,
                                    fg: user.isActive
                                        ? AppColors.statusSelesai
                                        : AppColors.error,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: user.isActive,
                          onChanged: isSelf
                              ? null
                              : (val) => _handleToggleActive(user, val),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Widget _buildCategoriesTab(AsyncValue<List<Category>> categoriesAsync) {
    return categoriesAsync.when(
      loading: () => const SkeletonLoading(itemCount: 3),
      error: (_, _) => ErrorState(
        message: 'Gagal memuat daftar kategori.',
        onRetry: () => ref.invalidate(categoriesProvider),
      ),
      data: (categories) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.base,
            AppSpacing.sm,
            AppSpacing.base,
            AppSpacing.xxl,
          ),
          children: [
            GradientButton(
              label: 'Tambah Kategori Baru',
              icon: Icons.add_circle_outline_rounded,
              onPressed: _openCreateCategoryDialog,
            ),
            const SizedBox(height: AppSpacing.base),
            if (categories.isEmpty)
              const EmptyState(
                message: 'Belum ada kategori fasilitas aktif.',
                icon: Icons.category_outlined,
              )
            else
              ...categories.map(
                (category) => Padding(
                  key: ValueKey('cat_${category.id}'),
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: GlassCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.base,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius:
                                BorderRadius.circular(AppRadius.medium),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.category_outlined,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            category.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Arsipkan Kategori',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: () => _confirmSoftDeleteCategory(category),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

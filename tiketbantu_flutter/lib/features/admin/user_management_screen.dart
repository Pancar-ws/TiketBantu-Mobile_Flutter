import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/role.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/adaptive_scaffold.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/models/category.dart';
import '../../domain/models/user.dart' as domain;
import '../../providers.dart';
import 'admin_notifier.dart';

enum _ManagementTab { users, categories }

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({
    super.key,
    this.initialShowCategories = false,
  });

  final bool initialShowCategories;

  @override
  ConsumerState<UserManagementScreen> createState() =>
      _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  late _ManagementTab _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialShowCategories
        ? _ManagementTab.categories
        : _ManagementTab.users;
  }

  @override
  void didUpdateWidget(covariant UserManagementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialShowCategories != widget.initialShowCategories) {
      _activeTab = widget.initialShowCategories
          ? _ManagementTab.categories
          : _ManagementTab.users;
    }
  }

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
                  child: const Text('Simpan'),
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
        title: const Text('Tambah Kategori Sarpras'),
        content: Form(
          key: formKey,
          child: AppTextField(
            controller: nameController,
            label: '',
            hintText: 'Nama Kategori (contoh: Sanitasi Gedung)',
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
          TextButton(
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
            child: const Text(
              'Simpan',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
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
          'Kategori "${category.name}" akan diarsipkan dan tidak tampil pada pilihan buat aduan baru. Lanjutkan?',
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
    final textTheme = Theme.of(context).textTheme;

    return AdaptiveScaffold(
      currentRoute: AppRoutes.userManagement,
      role: session.role,
      onNavigate: (route) => context.go(route),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.base,
                AppSpacing.md,
                AppSpacing.base,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kelola Master Data',
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Tooltip(
                    message: _activeTab == _ManagementTab.users
                        ? 'Tambah Akun Baru'
                        : 'Tambah Kategori Sarpras',
                    child: Material(
                      color: AppColors.primary,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _activeTab == _ManagementTab.users
                            ? _openCreateUserDialog
                            : _openCreateCategoryDialog,
                        customBorder: const CircleBorder(),
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(
                            Icons.add_rounded,
                            color: AppColors.onPrimary,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.hairline),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _UnderlineTabButton(
                      label: 'Akun Pengguna',
                      selected: _activeTab == _ManagementTab.users,
                      onTap: () =>
                          setState(() => _activeTab = _ManagementTab.users),
                    ),
                  ),
                  Expanded(
                    child: _UnderlineTabButton(
                      label: 'Kategori Masalah',
                      selected: _activeTab == _ManagementTab.categories,
                      onTap: () =>
                          setState(() => _activeTab = _ManagementTab.categories),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _activeTab == _ManagementTab.users
                  ? _buildUsersTab(
                      usersAsync: usersAsync,
                      currentUserId: session.userId,
                    )
                  : _buildCategoriesTab(categoriesAsync: categoriesAsync),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab({
    required AsyncValue<List<domain.User>> usersAsync,
    required int currentUserId,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return usersAsync.when(
      loading: () => const SkeletonLoading(itemCount: 4),
      error: (_, _) => ErrorState(
        message: 'Gagal memuat daftar pengguna.',
        onRetry: () => ref.invalidate(allUsersProvider),
      ),
      data: (users) {
        if (users.isEmpty) {
          return const EmptyState(
            message: 'Belum ada akun terdaftar.',
            icon: Icons.people_outline_rounded,
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(allUsersProvider);
            await ref.read(allUsersProvider.future);
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.base,
                  AppSpacing.base,
                  AppSpacing.base,
                  116,
                ),
                itemCount: users.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final user = users[index];
                  final isSelf = user.id == currentUserId;
                  return GlassCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.base,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        InitialsAvatar(
                          name: user.name,
                          radius: 22,
                          soft: false,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      user.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  _UserRoleTag(role: user.role),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.inkMuted,
                                ),
                              ),
                              if (user.nimNip != null &&
                                  user.nimNip!.isNotEmpty)
                                Text(
                                  'ID/NIM: ${user.nimNip}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Switch(
                          value: user.isActive,
                          activeTrackColor: AppColors.primary,
                          onChanged: isSelf
                              ? null
                              : (val) => _handleToggleActive(user, val),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoriesTab({
    required AsyncValue<List<Category>> categoriesAsync,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return categoriesAsync.when(
      loading: () => const SkeletonLoading(itemCount: 3),
      error: (_, _) => ErrorState(
        message: 'Gagal memuat daftar kategori.',
        onRetry: () => ref.invalidate(categoriesProvider),
      ),
      data: (categories) {
        if (categories.isEmpty) {
          return EmptyState(
            message: 'Belum ada kategori fasilitas aktif.',
            icon: Icons.category_outlined,
            actionLabel: 'Tambah Kategori',
            onAction: _openCreateCategoryDialog,
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(categoriesProvider);
            await ref.read(categoriesProvider.future);
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.base,
                  AppSpacing.base,
                  AppSpacing.base,
                  116,
                ),
                itemCount: categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  return GlassCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.base,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.medium),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.category_outlined,
                            size: 20,
                            color: AppColors.onSecondaryContainer,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cat.name,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'ID Kategori: #${cat.id}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Arsipkan kategori',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: () => _confirmSoftDeleteCategory(cat),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _UnderlineTabButton extends StatelessWidget {
  const _UnderlineTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.primary : AppColors.inkMuted,
              ),
        ),
      ),
    );
  }
}

class _UserRoleTag extends StatelessWidget {
  const _UserRoleTag({required this.role});

  final Role role;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (role) {
      Role.admin => (const Color(0xFFF3E8FF), const Color(0xFF7E22CE)),
      Role.agen => (AppColors.brandIndigoSoft, AppColors.primary),
      Role.pelapor => (const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        role.dbValue,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

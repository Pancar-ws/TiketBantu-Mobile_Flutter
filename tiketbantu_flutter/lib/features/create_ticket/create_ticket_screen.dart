import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/adaptive_scaffold.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/state_views.dart';
import '../../providers.dart';
import 'create_ticket_notifier.dart';
import 'ticket_photo_picker_box.dart';

class CreateTicketScreen extends ConsumerStatefulWidget {
  const CreateTicketScreen({
    super.key,
    this.customPhotoPicker,
  });

  final PhotoPickCallback? customPhotoPicker;

  @override
  ConsumerState<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends ConsumerState<CreateTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _buildingController = TextEditingController();
  final _floorController = TextEditingController();
  final _roomController = TextEditingController();
  final _descriptionController = TextEditingController();

  int? _selectedCategoryId;
  File? _selectedPhoto;
  int? _selectedPhotoSizeBytes;
  bool _submittedOnce = false;

  @override
  void dispose() {
    _titleController.dispose();
    _buildingController.dispose();
    _floorController.dispose();
    _roomController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    setState(() => _submittedOnce = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedCategoryId == null) return;

    FocusScope.of(context).unfocus();
    final ticketId =
        await ref.read(createTicketProvider.notifier).createTicket(
              title: _titleController.text,
              description: _descriptionController.text,
              categoryId: _selectedCategoryId!,
              locationBuilding: _buildingController.text,
              locationFloor: _floorController.text,
              locationRoom: _roomController.text,
              selectedPhoto: _selectedPhoto,
            );

    if (!mounted) return;
    if (ticketId != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Aduan berhasil dibuat')),
        );
      context.go(AppRoutes.ticketDetailPath(ticketId));
    } else {
      final error = ref.read(createTicketProvider).errorMessage;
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

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final submitState = ref.watch(createTicketProvider);
    final textTheme = Theme.of(context).textTheme;

    return AdaptiveScaffold(
      currentRoute: AppRoutes.createTicket,
      role: session.role,
      onNavigate: (route) => context.go(route),
      appBar: AppTopBar(
        title: 'Buat Aduan Baru',
        subtitle: 'Laporan bersifat publik untuk civitas kampus',
        onBackPressed: () => context.go(AppRoutes.feed),
      ),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(
          message: 'Gagal memuat daftar kategori fasilitas.',
          onRetry: () => ref.invalidate(categoriesProvider),
        ),
        data: (categories) {
          if (categories.isEmpty) {
            return const EmptyState(
              message:
                  'Belum ada kategori fasilitas aktif. Hubungi Admin Sarpras.',
              icon: Icons.category_outlined,
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.base,
              AppSpacing.base,
              AppSpacing.base,
              112,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(AppRadius.medium),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.public_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Semua aduan bersifat 100% publik. Civitas lain dapat mendukung aduan ini ("Saya Juga Mengalami") untuk menaikkan prioritas otomatis.',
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
                            if (submitState.errorMessage != null) ...[
                              _FormErrorBanner(
                                message: submitState.errorMessage!,
                              ),
                              const SizedBox(height: AppSpacing.base),
                            ],
                            Text(
                              'Informasi Aduan',
                              style: textTheme.titleLarge?.copyWith(
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.base),
                            AppTextField(
                              controller: _titleController,
                              label: 'Judul Aduan',
                              hintText: 'Contoh: Proyektor Ruang E.201 Mati',
                              maxLength: 120,
                              textInputAction: TextInputAction.next,
                              enabled: !submitState.isSubmitting,
                              prefixIcon: const Icon(
                                Icons.title_rounded,
                                color: AppColors.inkMuted,
                              ),
                              onChanged: (_) => ref
                                  .read(createTicketProvider.notifier)
                                  .clearError(),
                              validator: AppValidators.ticketTitle,
                            ),
                            const SizedBox(height: AppSpacing.base),
                            DropdownButtonFormField<int>(
                              initialValue: _selectedCategoryId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Kategori Permasalahan',
                                hintText: 'Pilih kategori fasilitas',
                                prefixIcon: const Icon(
                                  Icons.category_outlined,
                                  color: AppColors.inkMuted,
                                ),
                                filled: true,
                                fillColor: submitState.isSubmitting
                                    ? AppColors.surfaceContainer
                                    : AppColors.surface,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.input),
                                  borderSide: const BorderSide(
                                    color: AppColors.hairline,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.input),
                                  borderSide: const BorderSide(
                                    color: AppColors.hairline,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.input),
                                  borderSide: const BorderSide(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              items: categories
                                  .map(
                                    (cat) => DropdownMenuItem<int>(
                                      value: cat.id,
                                      child: Text(
                                        cat.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: submitState.isSubmitting
                                  ? null
                                  : (value) {
                                      setState(
                                        () => _selectedCategoryId = value,
                                      );
                                      ref
                                          .read(createTicketProvider.notifier)
                                          .clearError();
                                    },
                              validator: (value) => value == null
                                  ? 'Kategori permasalahan wajib dipilih.'
                                  : null,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'Lokasi Fasilitas',
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppTextField(
                              controller: _buildingController,
                              label: 'Gedung',
                              hintText: 'Contoh: Gedung E / Perpustakaan',
                              textInputAction: TextInputAction.next,
                              enabled: !submitState.isSubmitting,
                              prefixIcon: const Icon(
                                Icons.apartment_rounded,
                                color: AppColors.inkMuted,
                              ),
                              validator: (v) =>
                                  AppValidators.requiredLocation(v, 'Gedung'),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: AppTextField(
                                    controller: _floorController,
                                    label: 'Lantai',
                                    hintText: 'Contoh: 2',
                                    textInputAction: TextInputAction.next,
                                    enabled: !submitState.isSubmitting,
                                    prefixIcon: const Icon(
                                      Icons.layers_outlined,
                                      color: AppColors.inkMuted,
                                    ),
                                    validator: (v) =>
                                        AppValidators.requiredLocation(
                                      v,
                                      'Lantai',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: AppTextField(
                                    controller: _roomController,
                                    label: 'Ruangan',
                                    hintText: 'Contoh: E.201',
                                    textInputAction: TextInputAction.next,
                                    enabled: !submitState.isSubmitting,
                                    prefixIcon: const Icon(
                                      Icons.meeting_room_outlined,
                                      color: AppColors.inkMuted,
                                    ),
                                    validator: (v) =>
                                        AppValidators.requiredLocation(
                                      v,
                                      'Ruangan',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppTextField(
                              controller: _descriptionController,
                              label: 'Deskripsi Masalah',
                              hintText:
                                  'Jelaskan detail kerusakan, waktu kejadian, atau dampaknya pada kegiatan kampus...',
                              minLines: 4,
                              maxLines: 6,
                              maxLength: 1000,
                              enabled: !submitState.isSubmitting,
                              onChanged: (_) => ref
                                  .read(createTicketProvider.notifier)
                                  .clearError(),
                              validator: AppValidators.ticketDescription,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            TicketPhotoPickerBox(
                              selectedFile: _selectedPhoto,
                              selectedFileSizeBytes: _selectedPhotoSizeBytes,
                              enabled: !submitState.isSubmitting,
                              customPicker: widget.customPhotoPicker,
                              onPhotoSelected: (file, bytes) {
                                setState(() {
                                  _selectedPhoto = file;
                                  _selectedPhotoSizeBytes = bytes;
                                });
                              },
                              onPhotoRemoved: () {
                                setState(() {
                                  _selectedPhoto = null;
                                  _selectedPhotoSizeBytes = null;
                                });
                              },
                              onValidationError: (msg) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(msg),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                              },
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            GradientButton(
                              label: 'Kirim Aduan',
                              icon: Icons.send_rounded,
                              isLoading: submitState.isSubmitting,
                              onPressed: _handleSubmit,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FormErrorBanner extends StatelessWidget {
  const _FormErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: AppColors.error,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onErrorContainer,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

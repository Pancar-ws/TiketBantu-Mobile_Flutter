import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/role.dart';
import '../../core/constants/ticket_status.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/models/ticket.dart';
import '../../providers.dart';
import '../ticket_detail/detail_notifier.dart';
import 'create_ticket_notifier.dart';
import 'ticket_photo_picker_box.dart';

class EditTicketScreen extends ConsumerStatefulWidget {
  const EditTicketScreen({
    super.key,
    required this.ticketId,
    this.customPhotoPicker,
  });

  final int ticketId;
  final PhotoPickCallback? customPhotoPicker;

  @override
  ConsumerState<EditTicketScreen> createState() => _EditTicketScreenState();
}

class _EditTicketScreenState extends ConsumerState<EditTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _buildingController = TextEditingController();
  final _floorController = TextEditingController();
  final _roomController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _initialized = false;
  int? _selectedCategoryId;
  File? _newPhoto;
  int? _newPhotoSizeBytes;
  bool _removeExistingPhoto = false;
  bool _submittedOnce = false;

  String get _ticketCode => '#TKT-${widget.ticketId.toString().padLeft(4, '0')}';

  @override
  void dispose() {
    _titleController.dispose();
    _buildingController.dispose();
    _floorController.dispose();
    _roomController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _populateFormOnce(Ticket ticket) {
    if (_initialized) return;
    _initialized = true;
    _titleController.text = ticket.title;
    _buildingController.text = ticket.locationBuilding;
    _floorController.text = ticket.locationFloor;
    _roomController.text = ticket.locationRoom;
    _descriptionController.text = ticket.description;
    _selectedCategoryId = ticket.categoryId;
  }

  Future<void> _handleSave(Ticket existingTicket) async {
    setState(() => _submittedOnce = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedCategoryId == null) return;

    FocusScope.of(context).unfocus();
    final updated = await ref.read(createTicketProvider.notifier).updateTicket(
          existingTicket: existingTicket,
          title: _titleController.text,
          description: _descriptionController.text,
          categoryId: _selectedCategoryId!,
          locationBuilding: _buildingController.text,
          locationFloor: _floorController.text,
          locationRoom: _roomController.text,
          newPhoto: _newPhoto,
          removeExistingPhoto: _removeExistingPhoto,
        );

    if (!mounted) return;
    if (updated) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Perubahan aduan berhasil disimpan')),
        );
      context.go(AppRoutes.ticketDetailPath(widget.ticketId));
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
    final detailAsync = ref.watch(detailProvider(widget.ticketId));
    final categoriesAsync = ref.watch(categoriesProvider);
    final session = ref.watch(sessionProvider);
    final submitState = ref.watch(createTicketProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: 'Edit Aduan',
        subtitle: _ticketCode,
        onBackPressed: () =>
            context.go(AppRoutes.ticketDetailPath(widget.ticketId)),
      ),
      body: AppBackground(
        child: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => ErrorState(
            message: 'Gagal memuat data aduan untuk diedit.',
            onRetry: () => ref.invalidate(detailProvider(widget.ticketId)),
          ),
          data: (detailState) {
            final ticket = detailState.ticket;
            if (ticket == null) {
              return EmptyState(
                message: 'Aduan tidak ditemukan.',
                icon: Icons.search_off_rounded,
                actionLabel: 'Kembali ke Feed',
                onAction: () => context.go(AppRoutes.feed),
              );
            }

            final canEditOwner = session.userId == ticket.reporterId ||
                session.role == Role.admin;
            if (!canEditOwner) {
              return EmptyState(
                message: 'Anda tidak memiliki izin untuk mengedit aduan ini.',
                icon: Icons.lock_outline_rounded,
                actionLabel: 'Kembali ke Detail',
                onAction: () =>
                    context.go(AppRoutes.ticketDetailPath(ticket.id)),
              );
            }

            if (ticket.status != TicketStatus.baru) {
              return EmptyState(
                message:
                    'Aduan yang sudah diproses atau selesai tidak dapat diubah lagi.',
                icon: Icons.lock_clock_outlined,
                actionLabel: 'Kembali ke Detail',
                onAction: () =>
                    context.go(AppRoutes.ticketDetailPath(ticket.id)),
              );
            }

            _populateFormOnce(ticket);

            return categoriesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(
                message: 'Gagal memuat daftar kategori.',
                onRetry: () => ref.invalidate(categoriesProvider),
              ),
              data: (categories) {
                final activeCategoryExists =
                    categories.any((c) => c.id == _selectedCategoryId);
                final effectiveCategoryId =
                    activeCategoryExists ? _selectedCategoryId : null;
                final existingPhoto =
                    _removeExistingPhoto ? null : ticket.imageUrl;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.base),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.statusBaruBg,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.medium),
                              border: Border.all(
                                color:
                                    AppColors.statusBaru.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.edit_note_rounded,
                                  size: 20,
                                  color: AppColors.statusBaru,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Aduan hanya dapat diubah selama statusnya masih Baru dan belum diklaim Agen.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.statusBaru,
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
                                    Container(
                                      padding:
                                          const EdgeInsets.all(AppSpacing.md),
                                      decoration: BoxDecoration(
                                        color: AppColors.errorContainer,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.medium,
                                        ),
                                      ),
                                      child: Text(
                                        submitState.errorMessage!,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: AppColors.onErrorContainer,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.base),
                                  ],
                                  AppTextField(
                                    controller: _titleController,
                                    label: 'Judul Aduan',
                                    maxLength: 120,
                                    textInputAction: TextInputAction.next,
                                    enabled: !submitState.isSubmitting,
                                    prefixIcon: const Icon(
                                      Icons.title_rounded,
                                      color: AppColors.inkMuted,
                                    ),
                                    validator: AppValidators.ticketTitle,
                                  ),
                                  const SizedBox(height: AppSpacing.base),
                                  DropdownButtonFormField<int>(
                                    initialValue: effectiveCategoryId,
                                    isExpanded: true,
                                    decoration: InputDecoration(
                                      labelText: 'Kategori Permasalahan',
                                      prefixIcon: const Icon(
                                        Icons.category_outlined,
                                        color: AppColors.inkMuted,
                                      ),
                                      filled: true,
                                      fillColor: AppColors.surface,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.input,
                                        ),
                                        borderSide: const BorderSide(
                                          color: AppColors.hairline,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.input,
                                        ),
                                        borderSide: const BorderSide(
                                          color: AppColors.hairline,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.input,
                                        ),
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
                                        : (value) => setState(
                                              () => _selectedCategoryId = value,
                                            ),
                                    validator: (value) => value == null
                                        ? 'Kategori permasalahan wajib dipilih.'
                                        : null,
                                  ),
                                  const SizedBox(height: AppSpacing.base),
                                  AppTextField(
                                    controller: _buildingController,
                                    label: 'Gedung',
                                    textInputAction: TextInputAction.next,
                                    enabled: !submitState.isSubmitting,
                                    prefixIcon: const Icon(
                                      Icons.apartment_rounded,
                                      color: AppColors.inkMuted,
                                    ),
                                    validator: (v) =>
                                        AppValidators.requiredLocation(
                                      v,
                                      'Gedung',
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: AppTextField(
                                          controller: _floorController,
                                          label: 'Lantai',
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
                                  const SizedBox(height: AppSpacing.base),
                                  AppTextField(
                                    controller: _descriptionController,
                                    label: 'Deskripsi Masalah',
                                    minLines: 4,
                                    maxLines: 6,
                                    maxLength: 1000,
                                    enabled: !submitState.isSubmitting,
                                    validator: AppValidators.ticketDescription,
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  TicketPhotoPickerBox(
                                    selectedFile: _newPhoto,
                                    existingPhotoPath: existingPhoto,
                                    selectedFileSizeBytes: _newPhotoSizeBytes,
                                    enabled: !submitState.isSubmitting,
                                    customPicker: widget.customPhotoPicker,
                                    onPhotoSelected: (file, bytes) {
                                      setState(() {
                                        _newPhoto = file;
                                        _newPhotoSizeBytes = bytes;
                                        _removeExistingPhoto = false;
                                      });
                                    },
                                    onPhotoRemoved: () {
                                      setState(() {
                                        _newPhoto = null;
                                        _newPhotoSizeBytes = null;
                                        _removeExistingPhoto = true;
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
                                    label: 'Simpan Perubahan',
                                    icon: Icons.save_outlined,
                                    isLoading: submitState.isSubmitting,
                                    onPressed: () => _handleSave(ticket),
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
            );
          },
        ),
      ),
    );
  }
}

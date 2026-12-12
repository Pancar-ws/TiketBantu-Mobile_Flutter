import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/file_helper.dart';
import '../../core/widgets/app_button.dart';

typedef PhotoPickCallback = Future<File?> Function(ImageSource source);

/// Campus Glass photo attachment box (max 1 optional JPG/PNG photo <= 5 MB)
/// with local preview, file-size badge, replace action, and remove action.
class TicketPhotoPickerBox extends StatefulWidget {
  const TicketPhotoPickerBox({
    super.key,
    this.selectedFile,
    this.existingPhotoPath,
    this.selectedFileSizeBytes,
    this.enabled = true,
    required this.onPhotoSelected,
    required this.onPhotoRemoved,
    this.onValidationError,
    this.customPicker,
  });

  final File? selectedFile;
  final String? existingPhotoPath;
  final int? selectedFileSizeBytes;
  final bool enabled;
  final void Function(File file, int byteLength) onPhotoSelected;
  final VoidCallback onPhotoRemoved;
  final ValueChanged<String>? onValidationError;
  final PhotoPickCallback? customPicker;

  @override
  State<TicketPhotoPickerBox> createState() => _TicketPhotoPickerBoxState();
}

class _TicketPhotoPickerBoxState extends State<TicketPhotoPickerBox> {
  final ImagePicker _imagePicker = ImagePicker();
  String? _inlineError;
  bool _isPicking = false;

  File? get _activeFile {
    if (widget.selectedFile != null) return widget.selectedFile;
    final existing = widget.existingPhotoPath;
    if (existing != null && existing.trim().isNotEmpty) {
      return File(existing);
    }
    return null;
  }

  Future<void> _showSourceSheet() async {
    if (!widget.enabled || _isPicking) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Pilih Sumber Foto Bukti',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.onSurface,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Maksimal 1 foto format JPG/PNG dengan ukuran maksimal 5 MB.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: AppSpacing.base),
              ListTile(
                minVerticalPadding: AppSpacing.md,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryContainer,
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.primary,
                  ),
                ),
                title: const Text('Pilih dari Galeri'),
                subtitle: const Text('Ambil foto yang sudah tersimpan di HP'),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
              const SizedBox(height: AppSpacing.xs),
              ListTile(
                minVerticalPadding: AppSpacing.md,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.secondaryContainer,
                  child: Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.onSecondaryContainer,
                  ),
                ),
                title: const Text('Ambil dari Kamera'),
                subtitle: const Text('Foto langsung kondisi fasilitas kampus'),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;
    await _pickImage(source);
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _isPicking = true;
      _inlineError = null;
    });

    try {
      File? pickedFile;
      if (widget.customPicker != null) {
        pickedFile = await widget.customPicker!(source);
      } else {
        final xFile = await _imagePicker.pickImage(
          source: source,
          imageQuality: 85,
          maxWidth: 1920,
          maxHeight: 1920,
        );
        if (xFile != null) {
          pickedFile = File(xFile.path);
        }
      }

      if (pickedFile == null || !mounted) return;

      final byteLength = await FileHelper.validatePhotoFile(pickedFile);
      if (!mounted) return;
      widget.onPhotoSelected(pickedFile, byteLength);
    } on ArgumentError catch (error) {
      final msg = error.message?.toString() ?? 'Foto tidak memenuhi syarat.';
      if (mounted) {
        setState(() => _inlineError = msg);
        widget.onValidationError?.call(msg);
      }
    } catch (_) {
      const msg = 'Gagal mengambil foto. Pastikan izin kamera/galeri aktif.';
      if (mounted) {
        setState(() => _inlineError = msg);
        widget.onValidationError?.call(msg);
      }
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final activeFile = _activeFile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Lampiran Foto Bukti (Opsional)',
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(
                'Maks. 1 foto • 5 MB',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (activeFile != null)
          _buildPreviewCard(context, activeFile)
        else
          _buildEmptyPickerCard(context),
        if (_inlineError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 16,
                color: AppColors.error,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  _inlineError!,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.error),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyPickerCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.large);

    return Material(
      color: AppColors.surfaceVariant,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.enabled && !_isPicking ? _showSourceSheet : null,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 136),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isPicking)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              else
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_a_photo_outlined,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _isPicking ? 'Memproses foto...' : 'Tambah Foto Bukti',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Format JPG atau PNG • Ukuran maksimal 5 MB',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewCard(BuildContext context, File file) {
    final textTheme = Theme.of(context).textTheme;
    final sizeLabel = widget.selectedFileSizeBytes != null
        ? FileHelper.formatFileSize(widget.selectedFileSizeBytes!)
        : 'Foto tersimpan';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.large),
        border: Border.all(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.file(
                  file,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.surfaceVariant,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.broken_image_outlined,
                          size: 36,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Preview foto tidak tersedia',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: AppSpacing.md,
                bottom: AppSpacing.md,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.onSurface.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    'Foto Bukti • $sizeLabel',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppOutlinedButton(
                  label: 'Ganti Foto',
                  icon: Icons.photo_camera_outlined,
                  isFullWidth: false,
                  onPressed:
                      widget.enabled && !_isPicking ? _showSourceSheet : null,
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                      color: AppColors.error.withValues(alpha: 0.45),
                    ),
                    minimumSize: const Size(48, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                  ),
                  onPressed: widget.enabled && !_isPicking
                      ? () {
                          setState(() => _inlineError = null);
                          widget.onPhotoRemoved();
                        }
                      : null,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Hapus Foto'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

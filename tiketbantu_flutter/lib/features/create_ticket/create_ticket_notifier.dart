import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ticket_status.dart';
import '../../core/utils/file_helper.dart';
import '../../domain/models/ticket.dart';
import '../../providers.dart';
import '../feed/feed_notifier.dart';
import '../ticket_detail/detail_notifier.dart';

class CreateTicketState {
  const CreateTicketState({
    this.isSubmitting = false,
    this.errorMessage,
  });

  final bool isSubmitting;
  final String? errorMessage;

  CreateTicketState copyWith({
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CreateTicketState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CreateTicketNotifier extends Notifier<CreateTicketState> {
  @override
  CreateTicketState build() => const CreateTicketState();

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  /// Creates a new public ticket and optionally persists 1 validated local photo
  /// into `{ApplicationDocumentsDirectory}/ticket_photos/{ticketId}.jpg`.
  Future<int?> createTicket({
    required String title,
    required String description,
    required int categoryId,
    required String locationBuilding,
    required String locationFloor,
    required String locationRoom,
    File? selectedPhoto,
  }) async {
    state = const CreateTicketState(isSubmitting: true);
    try {
      final session = ref.read(sessionProvider);
      if (!session.isLoggedIn || session.userId <= 0) {
        throw StateError('Sesi tidak valid. Silakan masuk kembali.');
      }

      if (selectedPhoto != null) {
        await FileHelper.validatePhotoFile(selectedPhoto);
      }

      final ticketRepo = ref.read(ticketRepositoryProvider);
      final fileHelper = ref.read(fileHelperProvider);

      final ticketId = await ticketRepo.createTicket(
        title: title.trim(),
        description: description.trim(),
        categoryId: categoryId,
        locationBuilding: locationBuilding.trim(),
        locationFloor: locationFloor.trim(),
        locationRoom: locationRoom.trim(),
        reporterId: session.userId,
        imageUrl: null,
      );

      if (selectedPhoto != null) {
        final savedPath = await fileHelper.saveTicketPhoto(
          sourceFile: selectedPhoto,
          ticketId: ticketId,
        );
        await ticketRepo.updateTicket(
          ticketId: ticketId,
          editorId: session.userId,
          title: title.trim(),
          description: description.trim(),
          categoryId: categoryId,
          locationBuilding: locationBuilding.trim(),
          locationFloor: locationFloor.trim(),
          locationRoom: locationRoom.trim(),
          imageUrl: savedPath,
        );
      }

      ref.invalidate(feedProvider);
      ref.invalidate(userTicketStatsProvider(session.userId));
      ref.invalidate(monitoringStatsProvider);

      state = const CreateTicketState(isSubmitting: false);
      return ticketId;
    } catch (error) {
      state = CreateTicketState(
        isSubmitting: false,
        errorMessage: _extractErrorMessage(error),
      );
      return null;
    }
  }

  /// Edits an existing ticket (allowed only while status is still [TicketStatus.baru]).
  Future<bool> updateTicket({
    required Ticket existingTicket,
    required String title,
    required String description,
    required int categoryId,
    required String locationBuilding,
    required String locationFloor,
    required String locationRoom,
    File? newPhoto,
    required bool removeExistingPhoto,
  }) async {
    state = const CreateTicketState(isSubmitting: true);
    try {
      final session = ref.read(sessionProvider);
      if (!session.isLoggedIn || session.userId <= 0) {
        throw StateError('Sesi tidak valid. Silakan masuk kembali.');
      }
      if (existingTicket.status != TicketStatus.baru) {
        throw StateError('Hanya aduan berstatus Baru yang dapat diubah.');
      }

      final ticketRepo = ref.read(ticketRepositoryProvider);
      final fileHelper = ref.read(fileHelperProvider);

      String? finalImageUrl = existingTicket.imageUrl;
      String? fileToDeleteAfterUpdate;

      if (newPhoto != null) {
        finalImageUrl = await fileHelper.saveTicketPhoto(
          sourceFile: newPhoto,
          ticketId: existingTicket.id,
        );
      } else if (removeExistingPhoto) {
        fileToDeleteAfterUpdate = existingTicket.imageUrl;
        finalImageUrl = null;
      }

      await ticketRepo.updateTicket(
        ticketId: existingTicket.id,
        editorId: session.userId,
        title: title.trim(),
        description: description.trim(),
        categoryId: categoryId,
        locationBuilding: locationBuilding.trim(),
        locationFloor: locationFloor.trim(),
        locationRoom: locationRoom.trim(),
        imageUrl: finalImageUrl,
      );

      if (fileToDeleteAfterUpdate != null) {
        await fileHelper.deleteTicketPhoto(fileToDeleteAfterUpdate);
      }

      ref.invalidate(feedProvider);
      ref.invalidate(detailProvider(existingTicket.id));
      ref.invalidate(userTicketStatsProvider(session.userId));
      ref.invalidate(monitoringStatsProvider);

      state = const CreateTicketState(isSubmitting: false);
      return true;
    } catch (error) {
      state = CreateTicketState(
        isSubmitting: false,
        errorMessage: _extractErrorMessage(error),
      );
      return false;
    }
  }

  String _extractErrorMessage(Object error) {
    if (error is ArgumentError && error.message != null) {
      return error.message.toString();
    }
    if (error is StateError) {
      return error.message;
    }
    final raw = error.toString();
    for (final prefix in [
      'Bad state: ',
      'Invalid argument(s): ',
      'Exception: ',
    ]) {
      if (raw.startsWith(prefix)) {
        return raw.substring(prefix.length);
      }
    }
    return raw.isEmpty ? 'Gagal menyimpan aduan. Silakan coba lagi.' : raw;
  }
}

final createTicketProvider =
    NotifierProvider<CreateTicketNotifier, CreateTicketState>(
  CreateTicketNotifier.new,
);

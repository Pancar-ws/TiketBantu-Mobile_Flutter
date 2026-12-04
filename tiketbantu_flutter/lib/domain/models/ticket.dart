import '../../core/constants/ticket_status.dart';
import 'status_history.dart';

class Ticket {
  const Ticket({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    required this.locationBuilding,
    required this.locationFloor,
    required this.locationRoom,
    required this.status,
    this.imageUrl,
    required this.reporterId,
    required this.reporterName,
    this.agentId,
    this.agentName,
    required this.supportCount,
    required this.isSupportedByMe,
    this.commentCount = 0,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.statusHistories = const [],
  });

  final int id;
  final String title;
  final String description;
  final int categoryId;
  final String categoryName;
  final String locationBuilding;
  final String locationFloor;
  final String locationRoom;
  final TicketStatus status;
  final String? imageUrl;
  final int reporterId;
  final String reporterName;
  final int? agentId;
  final String? agentName;
  final int supportCount;
  final bool isSupportedByMe;
  final int commentCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final List<StatusHistory> statusHistories;

  String get formattedLocation =>
      '$locationBuilding • Lt. $locationFloor • $locationRoom';

  Ticket copyWith({
    int? id,
    String? title,
    String? description,
    int? categoryId,
    String? categoryName,
    String? locationBuilding,
    String? locationFloor,
    String? locationRoom,
    TicketStatus? status,
    String? imageUrl,
    int? reporterId,
    String? reporterName,
    int? agentId,
    String? agentName,
    int? supportCount,
    bool? isSupportedByMe,
    int? commentCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    List<StatusHistory>? statusHistories,
  }) {
    return Ticket(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      locationBuilding: locationBuilding ?? this.locationBuilding,
      locationFloor: locationFloor ?? this.locationFloor,
      locationRoom: locationRoom ?? this.locationRoom,
      status: status ?? this.status,
      imageUrl: imageUrl ?? this.imageUrl,
      reporterId: reporterId ?? this.reporterId,
      reporterName: reporterName ?? this.reporterName,
      agentId: agentId ?? this.agentId,
      agentName: agentName ?? this.agentName,
      supportCount: supportCount ?? this.supportCount,
      isSupportedByMe: isSupportedByMe ?? this.isSupportedByMe,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      statusHistories: statusHistories ?? this.statusHistories,
    );
  }
}

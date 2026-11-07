import 'package:flutter/foundation.dart';

enum DisputeStatus {
  open('open', 'Open'),
  underReview('under_review', 'Under Review'),
  resolved('resolved', 'Resolved'),
  dismissed('dismissed', 'Dismissed');

  final String value;
  final String label;
  const DisputeStatus(this.value, this.label);

  static DisputeStatus fromString(String val) {
    return DisputeStatus.values.firstWhere(
      (d) => d.value == val.toLowerCase(),
      orElse: () => DisputeStatus.open,
    );
  }
}

@immutable
class DisputeModel {
  final String id;
  final String bookingId;
  final String complainantId;
  final String reason;
  final String description;
  final DisputeStatus status;
  final String? resolutionNotes;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? resolvedAt;

  // Convenient alias
  String get userId => complainantId;

  const DisputeModel({
    required this.id,
    required this.bookingId,
    required this.complainantId,
    required this.reason,
    required this.description,
    this.status = DisputeStatus.open,
    this.resolutionNotes,
    required this.createdAt,
    this.updatedAt,
    this.resolvedAt,
  });

  factory DisputeModel.fromJson(Map<String, dynamic> json) {
    return DisputeModel(
      id: json['id'] as String,
      bookingId: json['booking_id'] as String? ?? '',
      complainantId: json['complainant_id'] as String? ?? json['user_id'] as String? ?? '',
      reason: json['reason'] as String? ?? 'General Issue',
      description: json['description'] as String? ?? '',
      status: DisputeStatus.fromString(json['status'] as String? ?? 'open'),
      resolutionNotes: json['resolution_notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
      resolvedAt: json['resolved_at'] != null
          ? DateTime.tryParse(json['resolved_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'booking_id': bookingId,
      'complainant_id': complainantId,
      'user_id': complainantId,
      'reason': reason,
      'description': description,
      'status': status.value,
      'resolution_notes': resolutionNotes,
      'created_at': createdAt.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      if (resolvedAt != null) 'resolved_at': resolvedAt!.toIso8601String(),
    };
  }

  DisputeModel copyWith({
    String? id,
    String? bookingId,
    String? complainantId,
    String? reason,
    String? description,
    DisputeStatus? status,
    String? resolutionNotes,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? resolvedAt,
  }) {
    return DisputeModel(
      id: id ?? this.id,
      bookingId: bookingId ?? this.bookingId,
      complainantId: complainantId ?? this.complainantId,
      reason: reason ?? this.reason,
      description: description ?? this.description,
      status: status ?? this.status,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}

import 'package:flutter/foundation.dart';

enum EnquiryStatus {
  pending('pending', 'Sent to Merchant'),
  quoted('quoted', 'Quote Received'),
  accepted('accepted', 'Confirmed'),
  declined('declined', 'Declined');

  final String value;
  final String label;
  const EnquiryStatus(this.value, this.label);

  static EnquiryStatus fromString(String val) {
    return EnquiryStatus.values.firstWhere(
      (s) => s.value == val.toLowerCase(),
      orElse: () => EnquiryStatus.pending,
    );
  }
}

@immutable
class EnquiryModel {
  final String id;
  final String customerId;
  final String businessId;
  final EnquiryStatus status;
  final DateTime tripDate;
  final int passengerCount;
  final double? quoteAmount;
  final bool customerConfirmed;
  final String? notes;
  final DateTime createdAt;
  final String? businessName;

  const EnquiryModel({
    required this.id,
    required this.customerId,
    required this.businessId,
    required this.status,
    required this.tripDate,
    required this.passengerCount,
    this.quoteAmount,
    this.customerConfirmed = false,
    this.notes,
    required this.createdAt,
    this.businessName,
  });

  factory EnquiryModel.fromJson(Map<String, dynamic> json) {
    return EnquiryModel(
      id: json['id'] as String,
      customerId: json['customer_id'] as String? ?? '',
      businessId: json['business_id'] as String? ?? '',
      status: EnquiryStatus.fromString(json['status'] as String? ?? 'pending'),
      tripDate: json['trip_date'] != null
          ? DateTime.tryParse(json['trip_date'] as String) ?? DateTime.now()
          : DateTime.now(),
      passengerCount: (json['passenger_count'] as num?)?.toInt() ?? 1,
      quoteAmount: (json['quote_amount'] as num?)?.toDouble(),
      customerConfirmed: (json['customer_confirmed'] as bool?) ?? false,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      businessName: json['business_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customer_id': customerId,
      'business_id': businessId,
      'status': status.value,
      'trip_date': tripDate.toIso8601String().split('T').first,
      'passenger_count': passengerCount,
      if (quoteAmount != null) 'quote_amount': quoteAmount,
      'customer_confirmed': customerConfirmed,
      if (notes != null) 'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

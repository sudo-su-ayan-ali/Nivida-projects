import 'package:flutter/foundation.dart';

enum BookingStatus {
  draft('draft', 'Draft Hold'),
  pendingPayment('pending_payment', 'Awaiting Payment'),
  confirmed('confirmed', 'Confirmed & Reserved'),
  completed('completed', 'Completed'),
  cancelled('cancelled', 'Cancelled'),
  refunded('refunded', 'Refund Processed');

  final String value;
  final String label;
  const BookingStatus(this.value, this.label);

  static BookingStatus fromString(String val) {
    return BookingStatus.values.firstWhere(
      (s) => s.value == val.toLowerCase(),
      orElse: () => BookingStatus.draft,
    );
  }
}

@immutable
class BookingModel {
  final String id;
  final String customerId;
  final String businessId;
  final String businessName;
  final String serviceType;
  final String serviceName;
  final DateTime serviceDate;
  final String serviceTime;
  final int passengerCount;
  final double totalAmount;
  final String currency;
  final BookingStatus status;
  final String? razorpayOrderId;
  final String? razorpayPaymentId;
  final String? razorpaySignature;
  final DateTime? paymentCapturedAt;
  final DateTime? expiresAt;
  final String? cancellationReason;
  final double refundAmount;
  final String? refundStatus;
  final String? specialRequests;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Convenient aliases
  String get userId => customerId;
  int get guestCount => passengerCount;
  DateTime? get holdExpiresAt => expiresAt;

  const BookingModel({
    required this.id,
    required this.customerId,
    required this.businessId,
    this.businessName = 'Pilgrimage Service Partner',
    required this.serviceType,
    this.serviceName = 'Standard Service',
    required this.serviceDate,
    this.serviceTime = '09:00',
    required this.passengerCount,
    required this.totalAmount,
    this.currency = 'INR',
    this.status = BookingStatus.draft,
    this.razorpayOrderId,
    this.razorpayPaymentId,
    this.razorpaySignature,
    this.paymentCapturedAt,
    this.expiresAt,
    this.cancellationReason,
    this.refundAmount = 0.0,
    this.refundStatus,
    this.specialRequests,
    required this.createdAt,
    this.updatedAt,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] as String,
      customerId: json['customer_id'] as String? ?? json['user_id'] as String? ?? '',
      businessId: json['business_id'] as String? ?? '',
      businessName: json['business_name'] as String? ?? 'Pilgrimage Service Partner',
      serviceType: json['service_type'] as String? ?? json['booking_type'] as String? ?? 'taxi_trip',
      serviceName: json['service_name'] as String? ?? 'Standard Service',
      serviceDate: json['service_date'] != null
          ? DateTime.tryParse(json['service_date'] as String) ?? DateTime.now()
          : DateTime.now(),
      serviceTime: json['service_time'] as String? ?? '09:00',
      passengerCount: (json['passenger_count'] as num?)?.toInt() ??
          (json['guest_count'] as num?)?.toInt() ??
          1,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'INR',
      status: BookingStatus.fromString(json['status'] as String? ?? 'draft'),
      razorpayOrderId: json['razorpay_order_id'] as String?,
      razorpayPaymentId: json['razorpay_payment_id'] as String?,
      razorpaySignature: json['razorpay_signature'] as String?,
      paymentCapturedAt: json['payment_captured_at'] != null
          ? DateTime.tryParse(json['payment_captured_at'] as String)
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'] as String)
          : (json['hold_expires_at'] != null
              ? DateTime.tryParse(json['hold_expires_at'] as String)
              : null),
      cancellationReason: json['cancellation_reason'] as String?,
      refundAmount: (json['refund_amount'] as num?)?.toDouble() ?? 0.0,
      refundStatus: json['refund_status'] as String?,
      specialRequests: json['special_requests'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customer_id': customerId,
      'user_id': customerId,
      'business_id': businessId,
      'business_name': businessName,
      'service_type': serviceType,
      'service_name': serviceName,
      'service_date': serviceDate.toIso8601String().split('T').first,
      'service_time': serviceTime,
      'passenger_count': passengerCount,
      'guest_count': passengerCount,
      'total_amount': totalAmount,
      'currency': currency,
      'status': status.value,
      'razorpay_order_id': razorpayOrderId,
      'razorpay_payment_id': razorpayPaymentId,
      'razorpay_signature': razorpaySignature,
      if (paymentCapturedAt != null) 'payment_captured_at': paymentCapturedAt!.toIso8601String(),
      if (expiresAt != null) 'expires_at': expiresAt!.toIso8601String(),
      'cancellation_reason': cancellationReason,
      'refund_amount': refundAmount,
      'refund_status': refundStatus,
      'special_requests': specialRequests,
      'created_at': createdAt.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  BookingModel copyWith({
    String? id,
    String? customerId,
    String? businessId,
    String? businessName,
    String? serviceType,
    String? serviceName,
    DateTime? serviceDate,
    String? serviceTime,
    int? passengerCount,
    double? totalAmount,
    String? currency,
    BookingStatus? status,
    String? razorpayOrderId,
    String? razorpayPaymentId,
    String? razorpaySignature,
    DateTime? paymentCapturedAt,
    DateTime? expiresAt,
    String? cancellationReason,
    double? refundAmount,
    String? refundStatus,
    String? specialRequests,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BookingModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      businessId: businessId ?? this.businessId,
      businessName: businessName ?? this.businessName,
      serviceType: serviceType ?? this.serviceType,
      serviceName: serviceName ?? this.serviceName,
      serviceDate: serviceDate ?? this.serviceDate,
      serviceTime: serviceTime ?? this.serviceTime,
      passengerCount: passengerCount ?? this.passengerCount,
      totalAmount: totalAmount ?? this.totalAmount,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      razorpayOrderId: razorpayOrderId ?? this.razorpayOrderId,
      razorpayPaymentId: razorpayPaymentId ?? this.razorpayPaymentId,
      razorpaySignature: razorpaySignature ?? this.razorpaySignature,
      paymentCapturedAt: paymentCapturedAt ?? this.paymentCapturedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      refundAmount: refundAmount ?? this.refundAmount,
      refundStatus: refundStatus ?? this.refundStatus,
      specialRequests: specialRequests ?? this.specialRequests,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

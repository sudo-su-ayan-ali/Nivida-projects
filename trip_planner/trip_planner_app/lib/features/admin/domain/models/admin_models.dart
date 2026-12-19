class AdminDashboardSummary {
  final int totalUsers;
  final int totalBusinesses;
  final int pendingBusinesses;
  final int totalDestinations;
  final int totalAttractions;
  final int totalStories;
  final int totalBookings;
  final int openDisputes;
  final int pendingWithdrawals;
  final double upiTopupsInr;
  final int activePredictions;
  final int activeNotices;

  const AdminDashboardSummary({
    this.totalUsers = 0,
    this.totalBusinesses = 0,
    this.pendingBusinesses = 0,
    this.totalDestinations = 0,
    this.totalAttractions = 0,
    this.totalStories = 0,
    this.totalBookings = 0,
    this.openDisputes = 0,
    this.pendingWithdrawals = 0,
    this.upiTopupsInr = 0,
    this.activePredictions = 0,
    this.activeNotices = 0,
  });

  factory AdminDashboardSummary.fromJson(Map<String, dynamic> json) {
    return AdminDashboardSummary(
      totalUsers: (json['total_users'] as num?)?.toInt() ?? 0,
      totalBusinesses: (json['total_businesses'] as num?)?.toInt() ?? 0,
      pendingBusinesses: (json['pending_businesses'] as num?)?.toInt() ?? 0,
      totalDestinations: (json['total_destinations'] as num?)?.toInt() ?? 0,
      totalAttractions: (json['total_attractions'] as num?)?.toInt() ?? 0,
      totalStories: (json['total_stories'] as num?)?.toInt() ?? 0,
      totalBookings: (json['total_bookings'] as num?)?.toInt() ?? 0,
      openDisputes: (json['open_disputes'] as num?)?.toInt() ?? 0,
      pendingWithdrawals: (json['pending_withdrawals'] as num?)?.toInt() ?? 0,
      upiTopupsInr: (json['upi_topups_inr'] as num?)?.toDouble() ?? 0,
      activePredictions: (json['active_predictions'] as num?)?.toInt() ?? 0,
      activeNotices: (json['active_notices'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminUserRow {
  final String id;
  final String email;
  final String? username;
  final String? fullName;
  final String? homeCity;
  final String role;
  final bool profileCompleted;
  final DateTime createdAt;

  const AdminUserRow({
    required this.id,
    required this.email,
    this.username,
    this.fullName,
    this.homeCity,
    required this.role,
    required this.profileCompleted,
    required this.createdAt,
  });

  factory AdminUserRow.fromJson(Map<String, dynamic> json) {
    return AdminUserRow(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      username: json['username'] as String?,
      fullName: json['full_name'] as String?,
      homeCity: json['home_city'] as String?,
      role: json['role'] as String? ?? 'traveller',
      profileCompleted: (json['profile_completed'] as bool?) ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class AdminBusinessRow {
  final String id;
  final String name;
  final String category;
  final String city;
  final String state;
  final bool isVerified;
  final String verificationStatus;
  final String? phone;

  const AdminBusinessRow({
    required this.id,
    required this.name,
    required this.category,
    required this.city,
    required this.state,
    required this.isVerified,
    required this.verificationStatus,
    this.phone,
  });

  factory AdminBusinessRow.fromJson(Map<String, dynamic> json) {
    return AdminBusinessRow(
      id: json['id'] as String? ?? '',
      name: (json['business_name'] ?? json['name'] ?? 'Business') as String,
      category: json['category'] as String? ?? 'stay',
      city: (json['city'] ?? json['operating_town']) as String? ?? '',
      state: json['state'] as String? ?? '',
      isVerified: (json['is_verified'] as bool?) ?? false,
      verificationStatus: (json['kyc_status'] ?? json['verification_status']) as String? ?? 'pending',
      phone: (json['contact_phone'] ?? json['phone']) as String?,
    );
  }
}

class AdminDestinationRow {
  final String id;
  final String nameEn;
  final String state;
  final String circuit;
  final bool isActive;

  const AdminDestinationRow({
    required this.id,
    required this.nameEn,
    required this.state,
    required this.circuit,
    required this.isActive,
  });

  factory AdminDestinationRow.fromJson(Map<String, dynamic> json) {
    return AdminDestinationRow(
      id: json['id'] as String? ?? '',
      nameEn: (json['name_en'] ?? json['name'] ?? '') as String,
      state: json['state'] as String? ?? '',
      circuit: json['circuit'] as String? ?? '',
      isActive: (json['is_active'] as bool?) ?? true,
    );
  }
}

class AdminStoryRow {
  final String id;
  final String title;
  final String authorName;
  final String targetDestination;
  final String mediaType;
  final bool isVerified;
  final int likesCount;
  final DateTime createdAt;

  const AdminStoryRow({
    required this.id,
    required this.title,
    required this.authorName,
    required this.targetDestination,
    required this.mediaType,
    required this.isVerified,
    required this.likesCount,
    required this.createdAt,
  });

  factory AdminStoryRow.fromJson(Map<String, dynamic> json) {
    return AdminStoryRow(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      authorName: json['author_name'] as String? ?? 'Yatri',
      targetDestination: json['target_destination'] as String? ?? '',
      mediaType: json['media_type'] as String? ?? 'photo',
      isVerified: (json['is_verified'] as bool?) ?? true,
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class AdminBookingRow {
  final String id;
  final String serviceName;
  final String businessName;
  final double totalAmount;
  final String status;
  final String paymentStatus;
  final DateTime createdAt;

  const AdminBookingRow({
    required this.id,
    required this.serviceName,
    required this.businessName,
    required this.totalAmount,
    required this.status,
    required this.paymentStatus,
    required this.createdAt,
  });

  factory AdminBookingRow.fromJson(Map<String, dynamic> json) {
    final paymentId = json['razorpay_payment_id'] as String?;
    return AdminBookingRow(
      id: json['id'] as String? ?? '',
      serviceName: (json['service_name'] ?? json['service_type']) as String? ?? 'Booking',
      businessName: (json['business_name'] ?? json['business_id']) as String? ?? '',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'pending_payment',
      paymentStatus: json['payment_status'] as String? ??
          (paymentId != null && paymentId.isNotEmpty ? 'paid' : 'unpaid'),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class AdminDisputeRow {
  final String id;
  final String bookingId;
  final String reason;
  final String description;
  final String status;
  final String? resolutionNotes;

  const AdminDisputeRow({
    required this.id,
    required this.bookingId,
    required this.reason,
    required this.description,
    required this.status,
    this.resolutionNotes,
  });

  factory AdminDisputeRow.fromJson(Map<String, dynamic> json) {
    return AdminDisputeRow(
      id: json['id'] as String? ?? '',
      bookingId: json['booking_id'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'open',
      resolutionNotes: json['resolution_notes'] as String?,
    );
  }
}

class AdminCrowdReportRow {
  final String id;
  final String attractionName;
  final String crowdLevel;
  final int? waitMinutes;
  final String? notes;
  final bool isVerified;
  final DateTime reportedAt;

  const AdminCrowdReportRow({
    required this.id,
    required this.attractionName,
    required this.crowdLevel,
    this.waitMinutes,
    this.notes,
    required this.isVerified,
    required this.reportedAt,
  });

  factory AdminCrowdReportRow.fromJson(Map<String, dynamic> json) {
    return AdminCrowdReportRow(
      id: json['id'] as String? ?? '',
      attractionName: (json['attraction_name'] ?? json['target_name'] ?? 'Site') as String,
      crowdLevel: json['crowd_level'] as String? ?? 'moderate',
      waitMinutes: (json['estimated_wait_minutes'] as num?)?.toInt(),
      notes: json['notes'] as String?,
      isVerified: (json['is_verified'] as bool?) ?? false,
      reportedAt: DateTime.tryParse(
            (json['created_at'] ?? json['reported_at']) as String? ?? '',
          ) ??
          DateTime.now(),
    );
  }
}

class AdminUpiTopupRow {
  final String id;
  final double amountInr;
  final int pointsCredited;
  final String upiVpa;
  final String upiTxnRef;
  final String status;
  final DateTime createdAt;

  const AdminUpiTopupRow({
    required this.id,
    required this.amountInr,
    required this.pointsCredited,
    required this.upiVpa,
    required this.upiTxnRef,
    required this.status,
    required this.createdAt,
  });

  factory AdminUpiTopupRow.fromJson(Map<String, dynamic> json) {
    return AdminUpiTopupRow(
      id: json['id'] as String? ?? '',
      amountInr: (json['amount_inr'] as num?)?.toDouble() ?? 0,
      pointsCredited: (json['points_credited'] as num?)?.toInt() ?? 0,
      upiVpa: json['upi_vpa'] as String? ?? '',
      upiTxnRef: json['upi_txn_ref'] as String? ?? '',
      status: json['status'] as String? ?? 'completed',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class AdminWithdrawalRow {
  final String id;
  final String userId;
  final double amountInr;
  final String method;
  final String status;
  final DateTime createdAt;

  const AdminWithdrawalRow({
    required this.id,
    required this.userId,
    required this.amountInr,
    required this.method,
    required this.status,
    required this.createdAt,
  });

  factory AdminWithdrawalRow.fromJson(Map<String, dynamic> json) {
    return AdminWithdrawalRow(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      amountInr: (json['amount_inr'] as num?)?.toDouble() ?? 0,
      method: json['method'] as String? ?? 'UPI',
      status: json['status'] as String? ?? 'pending',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class AdminNoticeRow {
  final String id;
  final String title;
  final String body;
  final String destinationName;
  final String severity;
  final String sourceName;
  final String? sourceUrl;
  final bool isActive;
  final DateTime createdAt;

  const AdminNoticeRow({
    required this.id,
    required this.title,
    required this.body,
    required this.destinationName,
    required this.severity,
    required this.sourceName,
    this.sourceUrl,
    required this.isActive,
    required this.createdAt,
  });

  factory AdminNoticeRow.fromJson(Map<String, dynamic> json) {
    return AdminNoticeRow(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      destinationName: json['destination_name'] as String? ?? 'Pan-India',
      severity: json['severity'] as String? ?? 'info',
      sourceName: json['source_name'] as String? ?? '',
      sourceUrl: json['source_url'] as String?,
      isActive: (json['is_active'] as bool?) ?? true,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class AdminAuditLogRow {
  final String id;
  final String actorEmail;
  final String action;
  final String targetTable;
  final String targetId;
  final Map<String, dynamic> details;
  final DateTime createdAt;

  const AdminAuditLogRow({
    required this.id,
    required this.actorEmail,
    required this.action,
    required this.targetTable,
    required this.targetId,
    required this.details,
    required this.createdAt,
  });

  factory AdminAuditLogRow.fromJson(Map<String, dynamic> json) {
    return AdminAuditLogRow(
      id: json['id'] as String? ?? '',
      actorEmail: json['actor_email'] as String? ?? 'operator',
      action: json['action'] as String? ?? '',
      targetTable: json['target_table'] as String? ?? '',
      targetId: json['target_id'] as String? ?? '',
      details: json['details'] is Map
          ? Map<String, dynamic>.from(json['details'] as Map)
          : const {},
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class AdminServiceHealth {
  final String name;
  final bool healthy;
  final int latencyMs;
  final String detail;

  const AdminServiceHealth({
    required this.name,
    required this.healthy,
    required this.latencyMs,
    required this.detail,
  });
}

class AdminAttractionRow {
  final String id;
  final String nameEn;
  final String category;
  final String? destinationId;
  final String? openingHours;
  final bool wheelchairAccessible;
  final bool seniorFriendly;

  const AdminAttractionRow({
    required this.id,
    required this.nameEn,
    required this.category,
    this.destinationId,
    this.openingHours,
    this.wheelchairAccessible = false,
    this.seniorFriendly = true,
  });

  factory AdminAttractionRow.fromJson(Map<String, dynamic> json) {
    final openTime = json['opening_time'] as String?;
    final closeTime = json['closing_time'] as String?;
    final hours = json['opening_hours'] as String? ??
        (openTime != null && closeTime != null ? '$openTime - $closeTime' : openTime);
    return AdminAttractionRow(
      id: json['id'] as String? ?? '',
      nameEn: (json['name_en'] ?? json['name'] ?? '') as String,
      category: json['category'] as String? ?? 'temple',
      destinationId: json['destination_id'] as String?,
      openingHours: hours,
      wheelchairAccessible: (json['wheelchair_accessible'] as bool?) ?? false,
      seniorFriendly: (json['senior_friendly'] as bool?) ??
          ((json['ropeway_available'] as bool?) ??
              ((json['wheelchair_accessible'] as bool?) ?? true)),
    );
  }
}

class AdminSponsoredAdRow {
  final String id;
  final String title;
  final String sponsorName;
  final String placement;
  final String destinationName;
  final String? imageUrl;
  final String? targetUrl;
  final bool isActive;
  final int impressions;
  final int clicks;

  const AdminSponsoredAdRow({
    required this.id,
    required this.title,
    required this.sponsorName,
    required this.placement,
    required this.destinationName,
    this.imageUrl,
    this.targetUrl,
    required this.isActive,
    this.impressions = 0,
    this.clicks = 0,
  });

  factory AdminSponsoredAdRow.fromJson(Map<String, dynamic> json) {
    return AdminSponsoredAdRow(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      sponsorName: json['sponsor_name'] as String? ?? '',
      placement: json['placement'] as String? ?? 'moments',
      destinationName: json['destination_name'] as String? ?? 'Pan-India',
      imageUrl: json['image_url'] as String?,
      targetUrl: json['target_url'] as String?,
      isActive: (json['is_active'] as bool?) ?? true,
      impressions: (json['impressions'] as num?)?.toInt() ?? 0,
      clicks: (json['clicks'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminSupportReportRow {
  final String id;
  final String reporterEmail;
  final String targetType;
  final String? targetId;
  final String reason;
  final String status;
  final String? adminReply;
  final DateTime createdAt;

  const AdminSupportReportRow({
    required this.id,
    required this.reporterEmail,
    required this.targetType,
    this.targetId,
    required this.reason,
    required this.status,
    this.adminReply,
    required this.createdAt,
  });

  factory AdminSupportReportRow.fromJson(Map<String, dynamic> json) {
    return AdminSupportReportRow(
      id: json['id'] as String? ?? '',
      reporterEmail: json['reporter_email'] as String? ?? 'User',
      targetType: json['target_type'] as String? ?? 'general',
      targetId: json['target_id'] as String?,
      reason: json['reason'] as String? ?? '',
      status: json['status'] as String? ?? 'open',
      adminReply: json['admin_reply'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

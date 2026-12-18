import 'package:flutter/foundation.dart';

@immutable
class UserProfile {
  final String id;
  final String? email;
  final String? phone;
  final String? fullName;
  final String? avatarUrl;
  final String? homeCity;
  final bool hasSeniorsOrChildren;
  final bool profileCompleted;
  final String role;
  final String dietaryPreference;
  final String locale;
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    this.email,
    this.phone,
    this.fullName,
    this.avatarUrl,
    this.homeCity,
    this.hasSeniorsOrChildren = false,
    this.profileCompleted = false,
    this.role = 'traveller',
    this.dietaryPreference = 'general',
    this.locale = 'en',
    required this.createdAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      homeCity: json['home_city'] as String?,
      hasSeniorsOrChildren: (json['has_seniors_or_children'] as bool?) ?? false,
      profileCompleted: (json['profile_completed'] as bool?) ?? false,
      role: (json['role'] as String?) ?? 'traveller',
      dietaryPreference: (json['dietary_preference'] as String?) ?? 'general',
      locale: (json['locale'] as String?) ?? 'en',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'phone': phone,
      'full_name': fullName,
      'avatar_url': avatarUrl,
      'home_city': homeCity,
      'has_seniors_or_children': hasSeniorsOrChildren,
      'profile_completed': profileCompleted,
      'role': role,
      'dietary_preference': dietaryPreference,
      'locale': locale,
      'created_at': createdAt.toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? email,
    String? phone,
    String? fullName,
    String? avatarUrl,
    String? homeCity,
    bool? hasSeniorsOrChildren,
    bool? profileCompleted,
    String? role,
    String? dietaryPreference,
    String? locale,
  }) {
    return UserProfile(
      id: id,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      homeCity: homeCity ?? this.homeCity,
      hasSeniorsOrChildren: hasSeniorsOrChildren ?? this.hasSeniorsOrChildren,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      role: role ?? this.role,
      dietaryPreference: dietaryPreference ?? this.dietaryPreference,
      locale: locale ?? this.locale,
      createdAt: createdAt,
    );
  }
}

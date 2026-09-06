class UserProfile {
  const UserProfile({
    required this.id,
    required this.phone,
    required this.fullName,
    required this.role,
    required this.isActive,
    this.preferredLanguage,
  });

  final String id;
  final String phone;
  final String? fullName;
  final String role;
  final bool isActive;

  /// The user's persisted language preference ("FR" | "EN" | "AR"), as
  /// returned by GET /users/me. Nullable so responses from older
  /// backend builds (before Phase 3A) still parse; callers decide how
  /// to handle a missing value.
  final String? preferredLanguage;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      phone: json['phone'] as String,
      fullName: json['fullName'] as String?,
      role: json['role'] as String,
      isActive: json['isActive'] as bool,
      preferredLanguage: json['preferredLanguage'] as String?,
    );
  }
}

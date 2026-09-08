/// Helpers for splitting the backend `fullName` into first/last name
/// and combining them back, keeping the existing `fullName` contract.
///
/// The backend stores a single name string; the client UI shows two
/// fields. The last name keeps every token after the first one so
/// multi-word names like "Abdel Karim Ben Ali" are not destroyed.
class ProfileName {
  ProfileName._();

  /// Splits [fullName] into `first` + `last`. Handles null, empty,
  /// one-word, two-word and multi-word names as well as extra
  /// whitespace.
  static ({String first, String last}) split(String? fullName) {
    final parts = (fullName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return (first: '', last: '');
    if (parts.length == 1) return (first: parts.first, last: '');
    return (first: parts.first, last: parts.sublist(1).join(' '));
  }

  /// Combines trimmed `first`/`last` fields into the single `fullName`
  /// the backend expects, avoiding accidental double spaces and empty
  /// results.
  static String combine({required String first, required String last}) {
    final f = first.trim();
    final l = last.trim();
    if (f.isEmpty) return l;
    if (l.isEmpty) return f;
    return '$f $l';
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.phone,
    required this.fullName,
    required this.role,
    required this.isActive,
    this.preferredLanguage,
    this.firstName,
    this.lastName,
    this.avatarUrl,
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

  /// Structured name parts returned by the backend (server-authoritative;
  /// `fullName` is derived from them). Nullable for backward
  /// compatibility with older backend builds and legacy rows.
  final String? firstName;
  final String? lastName;

  /// Relative API reference to the server-stored avatar
  /// (`/uploads/avatar/<opaque key>`), or null when the user has none.
  /// The app currently uses a local avatar as a fallback; this field is
  /// parsed so the model tolerates the new backend payload.
  final String? avatarUrl;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      phone: json['phone'] as String,
      fullName: json['fullName'] as String?,
      role: json['role'] as String,
      isActive: json['isActive'] as bool,
      preferredLanguage: json['preferredLanguage'] as String?,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
}

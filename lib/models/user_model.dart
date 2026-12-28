import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { farmer, advisor, facilitator, admin }

enum AccountStatus { active, pending, suspended }

/// The signed-in account, as reported by Firebase Authentication.
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.email,
    required this.emailVerified,
  });

  final String uid;
  final String email;
  final bool emailVerified;
}

/// The profile document stored at users/{uid}.
class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.village,
    required this.district,
    required this.role,
    required this.status,
    this.advisorId = '',
    this.facilitatorId = '',
    this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String village;
  final String district;
  final UserRole role;
  final AccountStatus status;
  final DateTime? createdAt;

  /// The advisor this farmer allowed to see their records.
  final String advisorId;

  /// Set when a village facilitator manages this farmer.
  final String facilitatorId;

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      createdAt: (map['createdAt'] is Timestamp) ? (map['createdAt'] as Timestamp).toDate() : null,
      advisorId: map['advisorId'] as String? ?? '',
      facilitatorId: map['facilitatorId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      village: map['village'] as String? ?? '',
      district: map['district'] as String? ?? '',
      role: UserRole.values.asNameMap()[map['role']] ?? UserRole.farmer,
      // Anything unrecognised is locked out, to be safe.
      status: AccountStatus.values.asNameMap()[map['status']] ??
          AccountStatus.suspended,
    );
  }
}

/// The fields a person types about themselves.
class ProfileDetails {
  const ProfileDetails({
    required this.name,
    required this.phone,
    required this.village,
    required this.district,
  });

  final String name;
  final String phone;
  final String village;
  final String district;

  Map<String, dynamic> toMap() => {
        'name': name.trim(),
        'phone': phone.trim(),
        'village': village.trim(),
        'district': district.trim(),
      };
}

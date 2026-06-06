import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  admin,
  madrassa,
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.madrassa:
        return 'Madrassa';
    }
  }

  String get value {
    switch (this) {
      case UserRole.admin:
        return 'admin';
      case UserRole.madrassa:
        return 'madrassa';
    }
  }

  static UserRole fromString(String value) {
    final normalized = value.trim().toLowerCase();
    switch (normalized) {
      case 'admin':
        return UserRole.admin;
      case 'madrassa':
        return UserRole.madrassa;
      default:
        return UserRole.madrassa;
    }
  }

  /// Parse role from Firestore (handles String or int enum index).
  static UserRole fromDynamic(dynamic value) {
    if (value == null) return UserRole.madrassa;
    if (value is int) {
      return value == 0 ? UserRole.admin : UserRole.madrassa;
    }
    return fromString(value.toString());
  }
}

class UserModel {
  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final UserRole role;
  final String? mosqueId;
  final String? mosqueName;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final bool isActive;
  final Map<String, dynamic>? additionalInfo;

  UserModel({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
    required this.role,
    this.mosqueId,
    this.mosqueName,
    required this.createdAt,
    this.lastLoginAt,
    this.isActive = true,
    this.additionalInfo,
  });

  bool get isAdmin => role == UserRole.admin;
  bool get isMadrassa => role == UserRole.madrassa;
  bool get canManageUsers => isAdmin || isMadrassa;
  bool get canManageFaculty => isAdmin || isMadrassa;
  bool get canManageStudents => isAdmin || isMadrassa;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'role': role.value,
      'mosqueId': mosqueId,
      'mosqueName': mosqueName,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'isActive': isActive,
      'additionalInfo': additionalInfo,
    };
  }

  /// Parse DateTime from Firestore (Timestamp or ISO String).
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    try {
      return DateTime.parse(value.toString());
    } catch (_) {
      return null;
    }
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      email: map['email'] ?? '',
      displayName: map['displayName'],
      photoUrl: map['photoUrl'],
      role: UserRoleExtension.fromDynamic(map['role']),
      mosqueId: map['mosqueId'],
      mosqueName: map['mosqueName'],
      createdAt: _parseDateTime(map['createdAt']) ?? DateTime.now(),
      lastLoginAt: _parseDateTime(map['lastLoginAt']),
      isActive: map['isActive'] ?? true,
      additionalInfo: map['additionalInfo'] != null
          ? Map<String, dynamic>.from(map['additionalInfo'])
          : null,
    );
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? displayName,
    String? photoUrl,
    UserRole? role,
    String? mosqueId,
    String? mosqueName,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    bool? isActive,
    Map<String, dynamic>? additionalInfo,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      mosqueId: mosqueId ?? this.mosqueId,
      mosqueName: mosqueName ?? this.mosqueName,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      isActive: isActive ?? this.isActive,
      additionalInfo: additionalInfo ?? this.additionalInfo,
    );
  }
}

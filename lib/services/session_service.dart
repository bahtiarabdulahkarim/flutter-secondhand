import 'package:flutter/foundation.dart';

import 'api_service.dart';

class SessionUser {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final List<String> roles;

  const SessionUser({
    required this.id,
    required this.name,
    required this.email,
    required this.roles,
    this.phone,
  });

  bool get isOwner => roles.contains('owner');
  bool get isAdmin => roles.contains('admin');

  // Owner dan admin boleh mengelola kendaraan, test drive, chat, dll.
  bool get isStaff => isOwner || isAdmin;

  String get roleLabel {
    if (isOwner) return 'Owner';
    if (isAdmin) return 'Admin';
    return 'Pelanggan';
  }

  factory SessionUser.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];

    return SessionUser(
      id: json['id']?.toString() ?? '',
      name: json['full_name']?.toString() ?? 'Pengguna',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      roles: rawRoles is List
          ? rawRoles.map((e) => e.toString()).toList()
          : <String>[],
    );
  }
}

// Menyimpan profil + role dari backend (GET /api/v1/me).
class Session {
  Session._();

  static final Session instance = Session._();

  final ValueNotifier<SessionUser?> user = ValueNotifier<SessionUser?>(null);

  SessionUser? get current => user.value;

  bool get isStaff => current?.isStaff ?? false;
  bool get isOwner => current?.isOwner ?? false;

  Future<void> load() async {
    final response = await ApiService.instance.getProfile();
    final data = response.data;

    if (data is Map && data['data'] is Map) {
      user.value = SessionUser.fromJson(
        Map<String, dynamic>.from(data['data'] as Map),
      );
    }
  }

  void clear() {
    user.value = null;
  }
}

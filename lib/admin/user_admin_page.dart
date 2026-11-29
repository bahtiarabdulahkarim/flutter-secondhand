import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

// Daftar pengguna. Admin & owner dapat melihat; hanya owner yang dapat mengubah role / status.
class UserAdminPage extends StatefulWidget {
  const UserAdminPage({super.key});

  @override
  State<UserAdminPage> createState() => _UserAdminPageState();
}

class _UserAdminPageState extends State<UserAdminPage> {
  final TextEditingController _search = TextEditingController();

  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  bool get _isOwner => Session.instance.isOwner;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await ApiService.instance.getUsers(search: _search.text.trim());
      final List<dynamic> data = response.data['data'] ?? [];

      if (!mounted) return;

      setState(() {
        _items = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = ApiService.errorMessage(error);
      });
    }
  }

  List<String> _rolesOf(Map<String, dynamic> user) {
    final roles = user['roles'];

    return roles is List ? roles.map((e) => e.toString()).toList() : <String>[];
  }

  String _roleLabel(List<String> roles) {
    if (roles.contains('owner')) return 'Owner';
    if (roles.contains('admin')) return 'Admin';
    return 'Pelanggan';
  }

  Future<void> _changeRole(Map<String, dynamic> user, String role) async {
    final ok = await confirmDialog(
      context,
      title: 'Ubah role?',
      message: '${user['full_name']} akan menjadi ${_roleLabel([role])}.',
      confirmLabel: 'Ubah',
    );

    if (!ok || !mounted) return;

    try {
      await ApiService.instance.setUserRoles(user['id'].toString(), [role]);

      if (!mounted) return;

      showSnack(context, 'Role berhasil diperbarui');
      _load();
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Future<void> _toggleActive(Map<String, dynamic> user) async {
    final active = user['is_active'] == true;

    final ok = await confirmDialog(
      context,
      title: active ? 'Nonaktifkan akun?' : 'Aktifkan akun?',
      message: active
          ? '${user['full_name']} tidak akan dapat menggunakan aplikasi.'
          : '${user['full_name']} akan dapat menggunakan aplikasi kembali.',
      confirmLabel: active ? 'Nonaktifkan' : 'Aktifkan',
      danger: active,
    );

    if (!ok || !mounted) return;

    try {
      await ApiService.instance.setUserActive(user['id'].toString(), !active);

      if (!mounted) return;

      showSnack(context, active ? 'Akun dinonaktifkan' : 'Akun diaktifkan');
      _load();
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = Session.instance.current?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengguna & Role')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              onSubmitted: (_) => _load(),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama, email, atau telepon...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ),
            ),
          ),
          if (!_isOwner)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Hanya owner yang dapat mengubah role dan status akun.',
                style: AppText.body(12, color: AppColors.textMuted),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Gagal memuat pengguna',
                    message: _error,
                    action: FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
                  )
                : _items.isEmpty
                ? const EmptyState(icon: Icons.person_search_outlined, title: 'Pengguna tidak ditemukan')
                : RefreshIndicator(
                    color: AppColors.gold,
                    backgroundColor: AppColors.surfaceElevated,
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final user = _items[index];
                        final roles = _rolesOf(user);
                        final active = user['is_active'] == true;
                        final isMe = user['id'].toString() == myId;
                        final name = user['full_name']?.toString() ?? '-';

                        return HairlineCard(
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.goldTint,
                                child: Text(
                                  name.isEmpty ? '?' : name[0].toUpperCase(),
                                  style: AppText.display(16, color: AppColors.gold),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isMe ? '$name (Anda)' : name,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.body(14, weight: FontWeight.w700),
                                    ),
                                    Text(
                                      user['email']?.toString() ?? '',
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.body(12, color: AppColors.textMuted),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      children: [
                                        MicroBadge(_roleLabel(roles)),
                                        if (!active)
                                          MicroBadge('Nonaktif', color: AppColors.error),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (_isOwner && !isMe)
                                PopupMenuButton<String>(
                                  color: AppColors.surfaceElevated,
                                  onSelected: (value) {
                                    if (value == 'toggle') {
                                      _toggleActive(user);
                                    } else {
                                      _changeRole(user, value);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    if (!roles.contains('admin'))
                                      const PopupMenuItem(value: 'admin', child: Text('Jadikan Admin')),
                                    if (!roles.contains('owner'))
                                      const PopupMenuItem(value: 'owner', child: Text('Jadikan Owner')),
                                    if (roles.contains('admin') || roles.contains('owner'))
                                      const PopupMenuItem(value: 'user', child: Text('Jadikan Pelanggan')),
                                    const PopupMenuDivider(),
                                    PopupMenuItem(
                                      value: 'toggle',
                                      child: Text(active ? 'Nonaktifkan akun' : 'Aktifkan akun'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

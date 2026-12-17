import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'about_us_page.dart';
import 'admin/user_admin_page.dart';
import 'admin/vehicle_form_page.dart';
import 'main.dart';
import 'services/session_service.dart';
import 'test_drive_page.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoggingOut = false;

  User? get _user => FirebaseAuth.instance.currentUser;

  String get _displayName {
    final fromSession = Session.instance.current?.name.trim();

    if (fromSession != null && fromSession.isNotEmpty) return fromSession;

    final name = _user?.displayName?.trim();

    if (name != null && name.isNotEmpty) return name;

    final email = _user?.email;

    if (email != null && email.isNotEmpty) return email.split('@').first;

    return 'Pengguna SecondHand';
  }

  String get _initial {
    final name = _displayName.trim();

    return name.isEmpty ? 'S' : name[0].toUpperCase();
  }

  Future<void> _logout() async {
    final confirmed = await confirmDialog(
      context,
      title: 'Keluar dari akun?',
      message: 'Kamu perlu login kembali untuk mengakses katalog SecondHand.',
      confirmLabel: 'Logout',
      danger: true,
    );

    if (!confirmed || !mounted) return;

    setState(() => _isLoggingOut = true);

    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (_) {
      if (!mounted) return;
      showSnack(context, 'Gagal logout. Silakan coba lagi.', error: true);
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  void _go(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  // Ganti mode tampilan (gelap / terang)
  Widget _themeItem() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.mode,
        builder: (context, mode, _) {
          final dark = mode == ThemeMode.dark;

          return HairlineCard(
            onTap: AppTheme.toggle,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.goldTint,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                  child: Icon(
                    dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                    size: 20,
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Mode Tampilan', style: AppText.body(14, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        dark ? 'Gelap' : 'Terang',
                        style: AppText.body(12, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                Switch(value: dark, onChanged: (_) => AppTheme.toggle()),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _menuItem(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HairlineCard(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.goldTint,
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: Icon(icon, size: 20, color: AppColors.gold),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body(14, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.body(12, color: AppColors.textMuted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = Session.instance.current;
    final isStaff = session?.isStaff ?? false;
    final isOwner = session?.isOwner ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HairlineCard(
                      borderColor: AppColors.hairlineGold,
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.goldTint,
                              borderRadius: BorderRadius.circular(AppRadii.control),
                              border: Border.all(color: AppColors.hairlineGoldStrong),
                            ),
                            child: Text(_initial, style: AppText.display(28, color: AppColors.gold)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _displayName,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.display(20, weight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  session?.email ?? _user?.email ?? '',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(13, color: AppColors.textMuted),
                                ),
                                const SizedBox(height: 10),
                                MicroBadge(
                                  session?.roleLabel ?? 'Pelanggan',
                                  icon: isStaff
                                      ? Icons.admin_panel_settings_outlined
                                      : Icons.person_outline_rounded,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const SectionLabel('Aktivitas'),
                    const SizedBox(height: 10),
                    _menuItem(
                      Icons.event_available_outlined,
                      isStaff ? 'Pengajuan Test Drive' : 'Test Drive Saya',
                      isStaff ? 'Setujui, tolak, atau selesaikan jadwal' : 'Riwayat dan status booking',
                      () => _go(const TestDrivePage()),
                    ),
                    if (isStaff) ...[
                      const SizedBox(height: 14),
                      SectionLabel(isOwner ? 'Manajemen (owner)' : 'Manajemen (admin)'),
                      const SizedBox(height: 10),
                      _menuItem(
                        Icons.add_circle_outline_rounded,
                        'Tambah Unit Kendaraan',
                        'Unggah foto dan data kendaraan baru',
                        () => _go(const VehicleFormPage()),
                      ),
                      _menuItem(
                        Icons.groups_outlined,
                        'Pengguna & Role',
                        isOwner
                            ? 'Atur role admin dan status akun'
                            : 'Lihat daftar pengguna',
                        () => _go(const UserAdminPage()),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const SectionLabel('Lainnya'),
                    const SizedBox(height: 10),
                    _themeItem(),
                    _menuItem(
                      Icons.info_outline_rounded,
                      'Tentang Kami',
                      'Gambaran showroom, kontak, dan tim pengembang',
                      () => _go(const AboutUsPage()),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: _isLoggingOut ? null : _logout,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: BorderSide(color: AppColors.error),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(_isLoggingOut ? 'Memproses...' : 'Logout'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

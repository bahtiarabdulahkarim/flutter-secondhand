import 'package:flutter/material.dart';

import 'login_page.dart';
import 'main.dart';
import 'model/kendaraan_model.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';
import 'widgets/showroom_section.dart';

// Halaman pengantar sebelum login: gambaran showroom + ajakan masuk / daftar.
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  List<Kendaraan> _preview = [];

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  // Katalog bersifat publik, jadi beberapa unit bisa ditampilkan sebelum login
  Future<void> _loadPreview() async {
    try {
      final response = await ApiService.instance.getVehicles(limit: 3);
      final List<dynamic> data = response.data['data'] ?? [];

      if (!mounted) return;

      setState(() {
        _preview = data
            .map((e) => Kendaraan.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      });
    } catch (_) {
      // Pratinjau hanya pelengkap
    }
  }

  void _openLogin({bool register = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LoginPage(startInRegister: register)),
    );
  }

  Widget _brand() {
    return Row(
      mainAxisSize: MainAxisSize.min,
          children: [
                ClipRect(
          child: SizedBox(
            width: 38,
            height: 32,
            child: Image.asset(
              'assets/images/logo_s.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SECONDHAND', style: AppText.display(16)),
            Text(
              'DRIVE BETTER, BUY SMARTER.',
              style: AppText.label(color: AppColors.gold).copyWith(fontSize: 12, letterSpacing: 0.6),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: _brand(),
        actions: [
          const ThemeToggleButton(),
          if (MediaQuery.sizeOf(context).width < 520)
            PopupMenuButton<String>(
              tooltip: 'Menu akun',
              onSelected: (value) {
                if (value == 'login') {
                  _openLogin();
                } else if (value == 'register') {
                  _openLogin(register: true);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'login',
                  child: Text('Masuk'),
                ),
                PopupMenuItem(
                  value: 'register',
                  child: Text('Daftar'),
                ),
              ],
            )
          else ...[
            TextButton(
              onPressed: _openLogin,
              child: const Text('Masuk'),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12, left: 4),
              child: FilledButton(
                onPressed: () => _openLogin(register: true),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: const Text('Daftar'),
              ),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final margin = width < 700 ? 18.0 : 40.0;
            final columns = width >= 1000 ? 3 : (width >= 700 ? 2 : 1);
            const gap = 16.0;
            final contentWidth = (width > 1100 ? 1100 : width) - margin * 2;
            final cardWidth = (contentWidth - gap * (columns - 1)) / columns;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(margin, 12, margin, 40),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // HERO
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(width < 600 ? 22 : 40),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.hairlineGold),
                          gradient: RadialGradient(
                            center: const Alignment(0, -1),
                            radius: 1.3,
                            colors: [
                              AppColors.gold.withValues(alpha: 0.08),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SHOWROOM MOBIL & MOTOR BEKAS',
                              style: AppText.label(color: AppColors.gold),
                            ),
                            const SizedBox(height: 14),
                            Text.rich(
                              TextSpan(
                                style: AppText.display(width < 600 ? 32 : 52),
                                children: [
                                  const TextSpan(text: 'Temukan Kendaraan\nyang Tepat untuk\n'),
                                  TextSpan(
                                    text: 'Perjalananmu.',
                                    style: AppText.display(
                                      width < 600 ? 32 : 52,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: Text(
                                'Telusuri koleksi mobil dan motor bekas pilihan kami, '
                                'jadwalkan test drive, dan konsultasi langsung dengan admin.',
                                style: AppText.body(
                                  15,
                                  color: AppColors.textSecondary,
                                  height: 1.7,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                FilledButton.icon(
                                  onPressed: () => _openLogin(register: true),
                                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                                  label: const Text('Mulai Jelajah'),
                                ),
                                OutlinedButton(
                                  onPressed: _openLogin,
                                  child: const Text('Sudah punya akun? Masuk'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // PRATINJAU UNIT
                      if (_preview.isNotEmpty) ...[
                        const SizedBox(height: 40),
                        const SectionLabel('Unit pilihan'),
                        const SizedBox(height: 6),
                        Text('Sekilas koleksi kami', style: AppText.display(24, weight: FontWeight.w600)),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final k in _preview)
                              SizedBox(
                                width: cardWidth,
                                child: VehicleCard(
                                  kendaraan: k,
                                  favorit: false,
                                  onTap: () => _openLogin(),
                                  onFavorite: () => _openLogin(),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Masuk untuk melihat detail unit, menyimpan favorit, dan booking test drive.',
                          style: AppText.body(13, color: AppColors.textMuted),
                        ),
                      ],

                      const SizedBox(height: 44),
                      const ShowroomSection(),

                      const SizedBox(height: 40),
                      Center(
                        child: Text(
                          'Sudah menjadi pelanggan kami?',
                          style: AppText.body(13, color: AppColors.textMuted),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: FilledButton(
                          onPressed: _openLogin,
                          child: const Text('Masuk ke Akun'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

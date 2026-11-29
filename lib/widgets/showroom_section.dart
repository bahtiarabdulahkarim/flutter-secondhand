import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/showroom_service.dart';
import '../theme/app_theme.dart';
import 'common.dart';

// Gambaran showroom: deskripsi, keunggulan, dan kontak.
// Dipakai di halaman pengantar (sebelum login) dan di About Us (setelah login).
class ShowroomSection extends StatefulWidget {
  const ShowroomSection({super.key});

  @override
  State<ShowroomSection> createState() => _ShowroomSectionState();
}

class _ShowroomSectionState extends State<ShowroomSection> {
  ShowroomInfo _info = ShowroomInfo.fallback;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final info = await ShowroomInfo.load();

    if (!mounted) return;

    setState(() => _info = info);
  }

  Future<void> _open(String url) async {
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );

      if (!ok && mounted) {
        showSnack(context, 'Tidak dapat membuka tautan', error: true);
      }
    } catch (_) {
      if (mounted) showSnack(context, 'Tidak dapat membuka tautan', error: true);
    }
  }

  String _digits(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

  Widget _pillar(IconData icon, String title, String text, double width) {
    return SizedBox(
      width: width,
      child: HairlineCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.goldTint,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(icon, color: AppColors.gold, size: 22),
            ),
            const SizedBox(height: 14),
            Text(title, style: AppText.display(17, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              text,
              style: AppText.body(13, color: AppColors.textMuted, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contactRow(IconData icon, String text, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: AppText.body(
                  14,
                  color: onTap != null ? AppColors.goldLight : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 820 ? 3 : 1;
        const gap = 14.0;
        final pillarWidth = (width - gap * (columns - 1)) / columns;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Tentang showroom'),
            const SizedBox(height: 10),
            Text(info.name, style: AppText.display(width < 600 ? 28 : 36)),
            const SizedBox(height: 4),
            Text(info.tagline, style: AppText.label(color: AppColors.gold)),
            const SizedBox(height: 16),
            Text(
              info.description,
              style: AppText.body(15, color: AppColors.textSecondary, height: 1.75),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                _pillar(
                  Icons.directions_car_filled_outlined,
                  'Koleksi Terkurasi',
                  'Setiap unit dilengkapi foto, spesifikasi, dan kondisi yang dicatat langsung oleh showroom.',
                  pillarWidth,
                ),
                _pillar(
                  Icons.event_available_outlined,
                  'Test Drive Terjadwal',
                  'Ajukan jadwal dari aplikasi dan pantau persetujuan dari tim kami.',
                  pillarWidth,
                ),
                _pillar(
                  Icons.forum_outlined,
                  'Konsultasi Langsung',
                  'Tanyakan stok, harga, dan kelengkapan unit lewat chat dengan admin.',
                  pillarWidth,
                ),
              ],
            ),
            if (info.hasContact) ...[
              const SizedBox(height: 24),
              HairlineCard(
                borderColor: AppColors.hairlineGold,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('Kunjungi & hubungi kami'),
                    const SizedBox(height: 10),
                    if (info.address.isNotEmpty)
                      _contactRow(Icons.place_outlined, info.address),
                    if (info.openingHours.isNotEmpty)
                      _contactRow(Icons.schedule_rounded, info.openingHours.join('\n')),
                    if (info.phone.isNotEmpty)
                      _contactRow(
                        Icons.call_outlined,
                        info.phone,
                        onTap: () => _open('tel:${info.phone}'),
                      ),
                    if (info.whatsapp.isNotEmpty)
                      _contactRow(
                        Icons.chat_outlined,
                        'WhatsApp ${info.whatsapp}',
                        onTap: () => _open('https://wa.me/${_digits(info.whatsapp)}'),
                      ),
                    if (info.email.isNotEmpty)
                      _contactRow(
                        Icons.mail_outline_rounded,
                        info.email,
                        onTap: () => _open('mailto:${info.email}'),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

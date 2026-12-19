import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme/app_theme.dart';
import 'widgets/common.dart';
import 'widgets/showroom_section.dart';

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  // Data anggota kelompok
  final List<Map<String, String>> members = const [
    {
      'name': 'Andhika Annas Satria',
      'nim': '25051204429',
      'photo': 'assets/team/Andhika.jpeg',
      'github': 'https://github.com/satriamahatir357',
    },
    {
      'name': 'Eka Fajar Deny Iswantoro',
      'nim': '25051204391',
      'photo': 'assets/team/deny.jpeg',
      'github': 'https://github.com/denzy-id',
    },
    {
      'name': 'Bahtiar Abdulah Karim',
      'nim': '25051204396',
      'photo': 'assets/team/bahtiar.jpeg',
      'github': 'https://github.com/bahtiarabdulahkarim',
    },
    {
      'name': 'Yesica Candra Carlota',
      'nim': '25051204423',
      'photo': 'assets/team/yesica.jpeg',
      'github': 'https://github.com/YesicaCandra',
    },
    {
      'name': 'Revaliza Aura Nabila',
      'nim': '25051204409',
      'photo': 'assets/team/revaliza.jpeg',
      'github': 'https://github.com/revalizaaura',
    },
    {
      'name': 'Mutiara Nur Hidayah',
      'nim': '25051204412',
      'photo': 'assets/team/mutiara.jpeg',
      'github': 'https://github.com/Her4nesss',
    },
    {
      'name': 'Dhea Sarrah Azzahra',
      'nim': '25051204432',
      'photo': 'assets/team/dhea.jpeg',
      'github': 'https://github.com/dheasarrah',
    },
  ];

  // Fungsi membuka GitHub
  Future<void> bukaGitHub(
    BuildContext context,
    String url,
  ) async {
    final Uri uri = Uri.parse(url);

    try {
      final berhasil = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!berhasil && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka GitHub'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Terjadi kesalahan saat membuka GitHub'),
          ),
        );
      }
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();

    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Widget _memberCard(BuildContext context, Map<String, String> member) {
    final name = member['name'] ?? '-';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  member['photo'] ?? '',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: AppColors.surfaceElevated,
                    alignment: Alignment.center,
                    child: Text(
                      _initials(name),
                      style: AppText.display(40, color: AppColors.gold),
                    ),
                  ),
                ),
                // Lapisan gelap tipis di bawah foto
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 70,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 10,
                  top: 10,
                  child: MicroBadge('Developer', icon: Icons.code_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display(15, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'NIM ${member['nim'] ?? '-'}',
                  style: AppText.body(13, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => bukaGitHub(context, member['github'] ?? ''),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: const Text('GitHub'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tentang Kami'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // GAMBARAN SHOWROOM
                const ShowroomSection(),

                const SizedBox(height: 56),
                const Divider(),
                const SizedBox(height: 44),

                // TIM PENGEMBANG
                const SectionLabel('Tim pengembang'),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Text(
                      'Di balik aplikasi SECONDHAND',
                      style: AppText.display(constraints.maxWidth < 600 ? 26 : 34),
                    );
                  },
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Text(
                    'Kami adalah tim pengembang aplikasi SECONDHAND yang berkomitmen '
                    'menghadirkan informasi kendaraan bekas dengan tampilan yang '
                    'mudah digunakan.',
                    style: AppText.body(
                      14.5,
                      color: AppColors.textSecondary,
                      height: 1.7,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
                    const gap = 14.0;
                    final cardWidth = (width - gap * (columns - 1)) / columns;

                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final member in members)
                          SizedBox(
                            width: cardWidth,
                            height: cardWidth + 156,
                            child: _memberCard(context, member),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

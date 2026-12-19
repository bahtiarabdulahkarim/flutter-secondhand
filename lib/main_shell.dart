import 'dart:async';

import 'package:flutter/material.dart';

import 'about_us_page.dart';
import 'chat_page.dart';
import 'favorite_page.dart';
import 'home_page.dart';
import 'inbox_page.dart';
import 'notification_page.dart';
import 'profile_page.dart';
import 'services/api_service.dart';
import 'services/session_service.dart';
import 'theme/app_theme.dart';

// Kerangka utama setelah login:
// - HP / layar sempit : bar navigasi di bawah
// - PC / tablet       : rail navigasi di sisi kiri
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with SingleTickerProviderStateMixin {
  static const int _home = 0;
  static const int _favorit = 1;
  static const int _chat = 2;
  static const int _notif = 3;
  static const int _profil = 4;

  // Halaman yang dipertahankan statusnya saat berpindah tab.
  // Chat & notifikasi sengaja dibuang agar polling berhenti saat tidak dilihat.
  static const Set<int> _keepAlive = {_home, _favorit, _profil};

  int _index = 0;
  int _favoriteRefreshToken = 0;
  int _tabChangeRequest = 0;
  final Set<int> _visited = {0};
  late final AnimationController _tabFadeController;

  // null = otomatis (melebar di layar >= 1100); true/false = pilihan pengguna
  bool? _railExtended;

  int _unreadNotif = 0;
  int _unreadChat = 0;
  Timer? _badgeTimer;

  bool get _isStaff => Session.instance.isStaff;

  @override
  void initState() {
    super.initState();

    _tabFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1,
    );

    _loadBadges();
    _badgeTimer = Timer.periodic(const Duration(seconds: 30), (_) => _loadBadges());
  }

  @override
  void dispose() {
    _badgeTimer?.cancel();
    _tabFadeController.dispose();
    super.dispose();
  }

  Future<void> _loadBadges() async {
    try {
      final results = await Future.wait([
        ApiService.instance.getUnreadNotificationCount(),
        ApiService.instance.getChatUnreadCount(),
      ]);

      if (!mounted) return;

      setState(() {
        _unreadNotif =
            int.tryParse('${results[0].data['data']?['unread_count'] ?? 0}') ?? 0;
        _unreadChat =
            int.tryParse('${results[1].data['data']?['unread_count'] ?? 0}') ?? 0;
      });
    } catch (_) {
      // Badge tidak kritis
    }
  }

  void _select(int index) {
    if (index == _index) {
      if (index == _favorit) {
        setState(() => _favoriteRefreshToken++);
      }
      _loadBadges();
      return;
    }

    final requestId = ++_tabChangeRequest;
    _tabFadeController.reverse().then((_) {
      if (!mounted || requestId != _tabChangeRequest) return;

      setState(() {
        _index = index;
        _visited.add(index);
        if (index == _favorit) _favoriteRefreshToken++;
      });

      _tabFadeController.forward();
      _loadBadges();
    });
  }

  Widget _page(int index) {
    switch (index) {
      case _home:
        return const HomePage();
      case _favorit:
        return FavoritePage(refreshToken: _favoriteRefreshToken);
      case _chat:
        return _isStaff ? const InboxPage() : const ChatPage();
      case _notif:
        return const NotificationPage();
      default:
        return const ProfilePage();
    }
  }

  Widget _content() {
    return FadeTransition(
      opacity: _tabFadeController,
      child: IndexedStack(
      index: _index,
      children: List.generate(5, (i) {
        final visible = i == _index;
        final kept = _keepAlive.contains(i) && _visited.contains(i);

        return (visible || kept) ? _page(i) : const SizedBox.shrink();
      }),
      ),
    );
  }

  Widget _badge(int count, Widget child) {
    return Badge(
      label: Text('$count'),
      isLabelVisible: count > 0,
      backgroundColor: AppColors.gold,
      textColor: AppColors.canvas,
      child: child,
    );
  }

  List<_Dest> get _destinations => [
    _Dest('Beranda', Icons.home_outlined, Icons.home_rounded, 0),
    _Dest('Favorit', Icons.favorite_border_rounded, Icons.favorite_rounded, 0),
    _Dest(
      _isStaff ? 'Inbox' : 'Chat',
      Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded,
      _unreadChat,
    ),
    _Dest(
      'Notifikasi',
      Icons.notifications_none_rounded,
      Icons.notifications_rounded,
      _unreadNotif,
    ),
    _Dest('Profil', Icons.person_outline_rounded, Icons.person_rounded, 0),
  ];

  Widget _railToggle(bool extended) {
    return Tooltip(
      message: extended ? 'Ciutkan menu' : 'Lebarkan menu',
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () => setState(() => _railExtended = !extended),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            extended ? Icons.menu_open_rounded : Icons.menu_rounded,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // Bagian atas rail hanya berisi tombol ciutkan/lebarkan (logo sudah ada di beranda)
  Widget _railHeader({required bool extended}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
      child: SizedBox(
        width: extended ? 216 : null,
        child: Align(
          alignment: extended ? Alignment.centerLeft : Alignment.center,
          child: _railToggle(extended),
        ),
      ),
    );
  }

  // Tombol bawah rail: rata kiri dengan label saat melebar, ikon saja saat ciut
  Widget _railAction({
    required IconData icon,
    required String label,
    required bool extended,
    required VoidCallback onTap,
  }) {
    if (!extended) {
      return IconButton(tooltip: label, onPressed: onTap, icon: Icon(icon));
    }

    return SizedBox(
      width: 216,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.textSecondary),
              const SizedBox(width: 18),
              Text(label, style: AppText.body(13.5, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileLayout(List<_Dest> dests) {
    return Scaffold(
      body: _content(),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.hairlineGold)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            for (final d in dests)
              NavigationDestination(
                icon: _badge(d.badge, Icon(d.icon)),
                selectedIcon: _badge(d.badge, Icon(d.selectedIcon)),
                label: d.label,
              ),
          ],
        ),
      ),
    );
  }

  Widget _desktopLayout(List<_Dest> dests, double width) {
    final extended = _railExtended ?? (width >= 1100);

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: _select,
            extended: extended,
            labelType: extended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            leading: _railHeader(extended: extended),
            destinations: [
              for (final d in dests)
                NavigationRailDestination(
                  icon: _badge(d.badge, Icon(d.icon)),
                  selectedIcon: _badge(d.badge, Icon(d.selectedIcon)),
                  label: Text(d.label),
                ),
            ],
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Divider(indent: extended ? 12 : 16, endIndent: extended ? 12 : 16),
                      const SizedBox(height: 6),
                      _railAction(
                        icon: Icons.info_outline_rounded,
                        label: 'Tentang Kami',
                        extended: extended,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AboutUsPage()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          VerticalDivider(width: 1, color: AppColors.hairline),
          Expanded(child: _content()),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final dests = _destinations;

    return width >= 800 ? _desktopLayout(dests, width) : _mobileLayout(dests);
  }
}

class _Dest {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int badge;

  const _Dest(this.label, this.icon, this.selectedIcon, this.badge);
}

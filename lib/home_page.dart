import 'dart:async';

import 'package:flutter/material.dart';

import 'admin/vehicle_form_page.dart';
import 'detail_page.dart';
import 'model/kendaraan_model.dart';
import 'services/api_service.dart';
import 'services/favorite_store.dart';
import 'services/session_service.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

class HomePage extends StatefulWidget {
  final bool isActive;

  const HomePage({super.key, this.isActive = true});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const int _pageSize = 50;

  final TextEditingController _searchController = TextEditingController();

  Timer? _searchDebounce;
  Timer? _bannerTimer;

  final PageController _bannerController = PageController();
  int _bannerIndex = 0;

  // Banner promosi di bagian atas beranda
  static const List<Map<String, String>> _banners = [
    {
      'image': 'assets/images/banner.jpg',
      'label': 'VERIFIED PRE-OWNED SELECTION',
      'title': 'Koleksi Mobil & Motor Bekas Premium',
    },
    {
      'image': 'assets/images/banner2.jpg',
      'label': 'PROMO SPESIAL',
      'title': 'Cicilan Ringan & Garansi Mesin',
    },
    {
      'image': 'assets/images/banner3.jpg',
      'label': 'LAYANAN TRADE-IN',
      'title': 'Tukar Tambah Kendaraan Semudah Kilat',
    },
  ];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  String? _errorMessage;

  List<Kendaraan> _daftarKendaraan = [];

  String _kategoriAktif = 'Semua';
  String _urutanHarga = 'Default';
  String _statusAktif = 'available'; // khusus admin / owner


  bool get _isStaff => Session.instance.isStaff;

  @override
  void initState() {
    super.initState();

    // Jangan menahan katalog awal hanya karena endpoint kategori lambat.
    _loadKendaraan();
    _loadCategories().then((_) {
      if (mounted && _kategoriAktif != 'Semua') {
        _loadKendaraan();
      }
    });
    FavoriteStore.instance.load();
    FavoriteStore.instance.ids.addListener(_onFavoriteChanged);

    if (widget.isActive) _startBannerTimer();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive == widget.isActive) return;

    if (widget.isActive) {
      _startBannerTimer();
    } else {
      _stopBannerTimer();
    }
  }

  void _startBannerTimer() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !widget.isActive || !_bannerController.hasClients) return;

      _bannerController.animateToPage(
        (_bannerIndex + 1) % _banners.length,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  void _stopBannerTimer() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    FavoriteStore.instance.ids.removeListener(_onFavoriteChanged);
    _stopBannerTimer();
    _bannerController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  final Map<String, String> _categorySlugs = {};

  Future<void> _loadCategories() async {
    try {
      final response = await ApiService.instance.getCategories();
      final responseData = response.data;
      final rawData = responseData is Map ? responseData['data'] : null;
      if (rawData is! List) return;

      for (final item in rawData) {
        if (item is! Map) continue;
        final name = item['name']?.toString().trim().toLowerCase();
        final slug = item['slug']?.toString().trim().toLowerCase();
        if (name != null && name.isNotEmpty && slug != null && slug.isNotEmpty) {
          _categorySlugs[name] = slug;
          if (name.contains('mobil') || slug.contains('mobil')) {
            _categorySlugs['mobil'] = slug;
          }
          if (name.contains('motor') || slug.contains('motor')) {
            _categorySlugs['motor'] = slug;
          }
        }
      }
    } catch (_) {
      // Filter lokal tetap tersedia jika endpoint kategori sedang tidak bisa diakses.
    }
  }

  int _loadRequestId = 0;

  Future<void> _loadKendaraan({bool append = false}) async {
    if (append && (_isLoading || _isLoadingMore || !_hasMore)) return;
    final requestId = ++_loadRequestId;

    if (append) {
      setState(() => _isLoadingMore = true);
    } else {
      setState(() {
        _isLoading = true;
        _isLoadingMore = false;
        _errorMessage = null;
        _page = 1;
      });
    }

    try {
      final nextPage = append ? _page + 1 : 1;
      final response = await ApiService.instance.getVehicles(
        page: nextPage,
        limit: _pageSize,
        search: _searchController.text.trim(),
        category: _categorySlugs[_kategoriAktif.toLowerCase()],
        status: _isStaff ? _statusAktif : null,
        sort: switch (_urutanHarga) {
          'Termurah' => 'price_asc',
          'Termahal' => 'price_desc',
          _ => 'newest',
        },
      );

      final responseData = response.data;
      final rawData = responseData is Map ? responseData['data'] : null;
      final List<dynamic> data = rawData is List ? rawData : <dynamic>[];
      final hasil = data
          .map((item) => Kendaraan.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      final pagination = responseData is Map && responseData['pagination'] is Map
          ? Map<String, dynamic>.from(responseData['pagination'] as Map)
          : <String, dynamic>{};
      final totalPages = int.tryParse('${pagination['totalPages'] ?? ''}');

      if (!mounted || requestId != _loadRequestId) return;

      setState(() {
        _daftarKendaraan = append ? [..._daftarKendaraan, ...hasil] : hasil;
        _page = nextPage;
        _hasMore = totalPages != null
            ? nextPage < totalPages
            : hasil.length >= _pageSize;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != _loadRequestId) return;

      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _errorMessage = ApiService.errorMessage(error);
      });
    }
  }

  void _onFavoriteChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleFavorit(Kendaraan k) async {
    final id = k.id;
    if (id == null) return;

    final error = await FavoriteStore.instance.toggle(id);

    if (error != null && mounted) {
      showSnack(context, error, error: true);
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 450), _loadKendaraan);
  }

  List<Kendaraan> get _kendaraanTampil {
    final hasil = _daftarKendaraan.where((k) {
      return switch (_kategoriAktif) {
        'Semua' => true,
        'Unggulan' => k.unggulan,
        'Favorit' => FavoriteStore.instance.contains(k.id),
        _ => k.kategori.toLowerCase().contains(_kategoriAktif.toLowerCase()),
      };
    }).toList();

    return hasil;
  }

  Future<void> _openForm({Kendaraan? kendaraan}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => VehicleFormPage(kendaraan: kendaraan)),
    );

    if (changed == true) _loadKendaraan();
  }

  Future<void> _openDetail(Kendaraan k) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => DetailPage(kendaraan: k)),
    );


    if (changed == true) _loadKendaraan();
  }

  Future<void> _changeStatus(Kendaraan k, String status) async {
    try {
      await ApiService.instance.updateVehicle(k.id!, {'status': status});

      if (!mounted) return;

      showSnack(context, 'Status ${k.nama} diubah menjadi ${statusLabelOf(status)}');
      _loadKendaraan();
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Future<void> _delete(Kendaraan k) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus unit?',
      message: '${k.nama} akan dihapus dari katalog.',
      confirmLabel: 'Hapus',
      danger: true,
    );

    if (!ok || !mounted) return;

    try {
      await ApiService.instance.deleteVehicle(k.id!);

      if (!mounted) return;

      showSnack(context, 'Unit berhasil dihapus');
      _loadKendaraan();
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Widget _staffMenu(Kendaraan k) {
    return PopupMenuButton<String>(
      tooltip: 'Kelola unit',
      color: AppColors.surfaceElevated,
      icon: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.canvas.withValues(alpha: 0.6),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.more_horiz_rounded, size: 18),
      ),
      onSelected: (value) {
        switch (value) {
          case 'edit':
            _openForm(kendaraan: k);
          case 'delete':
            _delete(k);
          default:
            _changeStatus(k, value);
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'edit', child: Text('Edit unit')),
        if (k.status != 'available')
          const PopupMenuItem(value: 'available', child: Text('Tandai Tersedia')),
        if (k.status != 'reserved')
          const PopupMenuItem(value: 'reserved', child: Text('Tandai Dipesan')),
        if (k.status != 'sold')
          const PopupMenuItem(value: 'sold', child: Text('Tandai Terjual')),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'delete', child: Text('Hapus')),
      ],
    );
  }

  Widget _bannerSlide(Map<String, String> data, double width) {
    final height = width < 600 ? 180.0 : 240.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            data['image']!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: AppColors.surfaceElevated,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 32),
              child: Icon(
                Icons.directions_car_filled_outlined,
                size: height * 0.5,
                color: AppColors.hairlineGold,
              ),
            ),
          ),
          // Lapisan gelap agar teks tetap terbaca di mode terang maupun gelap
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.black.withValues(alpha: 0.78),
                  Colors.black.withValues(alpha: 0.25),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(width < 600 ? 22 : 38),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data['label']!,
                  style: AppText.label(color: const Color(0xFFD8BC79)),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Text(
                    data['title']!,
                    style: AppText.display(
                      width < 600 ? 22 : 32,
                      color: const Color(0xFFF4F0E8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _promoBanner(double width) {
    final height = width < 600 ? 180.0 : 240.0;

    return Column(
      children: [
        SizedBox(
          height: height,
          child: PageView.builder(
            controller: _bannerController,
            itemCount: _banners.length,
            onPageChanged: (i) => setState(() => _bannerIndex = i),
            itemBuilder: (_, i) => _bannerSlide(_banners[i], width),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final active = i == _bannerIndex;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 22 : 8,
              height: 4,
              decoration: BoxDecoration(
                color: active ? AppColors.gold : AppColors.hairlineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        labelStyle: AppText.body(
          13,
          color: selected ? AppColors.goldLight : AppColors.textMuted,
        ),
        side: BorderSide(
          color: selected ? AppColors.gold : AppColors.hairline,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tampil = _kendaraanTampil;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.16),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/logo_s_icon.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'SECONDHAND',
                overflow: TextOverflow.ellipsis,
                style: AppText.display(17, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _isStaff
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
              label: Text(
                'Tambah Unit',
                style: AppText.body(14, weight: FontWeight.w700, color: AppColors.canvas),
              ),
            )
          : null,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.gold,
          backgroundColor: AppColors.surfaceElevated,
          onRefresh: () async {
            await Future.wait([_loadKendaraan(), FavoriteStore.instance.load()]);
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final margin = width < 700 ? 16.0 : 40.0;
              final gap = width < 700 ? 12.0 : 24.0;
              final columns = width >= 1100 ? 3 : (width >= 700 ? 2 : 1);
              final colWidth =
                  (width - margin * 2 - gap * (columns - 1)) / columns;
              // Pertahankan ruang kartu saat ukuran teks sistem diperbesar.
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              final textScaleAllowance =
                  ((textScale - 1) * 180).clamp(0.0, 120.0);
              final cardHeight =
                  colWidth * 10 / 16 + 194 + textScaleAllowance;

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(margin, 8, margin, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _promoBanner(width),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: _onSearchChanged,
                                  decoration: InputDecoration(
                                    hintText: 'Cari merek, tipe, atau model...',
                                    prefixIcon: const Icon(Icons.search_rounded),
                                    suffixIcon: _searchController.text.isNotEmpty
                                        ? IconButton(
                                            onPressed: () {
                                              _searchController.clear();
                                              _onSearchChanged('');
                                            },
                                            icon: const Icon(Icons.close_rounded),
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              PopupMenuButton<String>(
                                tooltip: 'Urutkan harga',
                                color: AppColors.surfaceElevated,
                                initialValue: _urutanHarga,
                                onSelected: (v) {
                                  setState(() => _urutanHarga = v);
                                  _loadKendaraan();
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'Default', child: Text('Urutan standar')),
                                  PopupMenuItem(value: 'Termurah', child: Text('Harga termurah')),
                                  PopupMenuItem(value: 'Termahal', child: Text('Harga termahal')),
                                ],
                                child: Container(
                                  height: 48,
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceElevated,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: AppColors.hairlineStrong),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.swap_vert_rounded, size: 18),
                                      SizedBox(width: 6),
                                      Text('Urutkan'),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final label in const [
                                  'Semua',
                                  'Mobil',
                                  'Motor',
                                  'Unggulan',
                                  'Favorit',
                                ])
                                  _chip(
                                    label,
                                    _kategoriAktif == label,
                                    () {
                                      setState(() => _kategoriAktif = label);
                                      if (label == 'Mobil' || label == 'Motor' || label == 'Semua') {
                                        _loadKendaraan();
                                      }
                                    },
                                  ),
                              ],
                            ),
                          ),
                          if (_isStaff) ...[
                            const SizedBox(height: 14),
                            const SectionLabel('Status unit (admin)'),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final entry in const {
                                    'available': 'Tersedia',
                                    'reserved': 'Dipesan',
                                    'sold': 'Terjual',
                                    'all': 'Semua',
                                  }.entries)
                                    _chip(entry.value, _statusAktif == entry.key, () {
                                      setState(() => _statusAktif = entry.key);
                                      _loadKendaraan();
                                    }),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Text(
                            '${tampil.length} UNIT DITEMUKAN',
                            style: AppText.label(),
                          ),
                          const SizedBox(height: 14),
                        ],
                      ),
                    ),
                  ),
                  if (_isLoading)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_errorMessage != null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Gagal memuat katalog',
                        message: _errorMessage,
                        action: FilledButton(
                          onPressed: _loadKendaraan,
                          child: const Text('Coba Lagi'),
                        ),
                      ),
                    )
                  else if (tampil.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'Unit tidak ditemukan',
                        message: 'Coba ubah kata kunci atau filter pencarian.',
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: margin),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: gap,
                          mainAxisSpacing: gap,
                          mainAxisExtent: cardHeight,
                        ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final k = tampil[index];

                          return VehicleCard(
                            kendaraan: k,
                            favorit: FavoriteStore.instance.contains(k.id),
                            onTap: () => _openDetail(k),
                            onFavorite: () => _toggleFavorit(k),
                            staffMenu: _isStaff ? _staffMenu(k) : null,
                          );
                        }, childCount: tampil.length),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
                      child: _hasMore && !_isLoading
                          ? Center(
                              child: OutlinedButton(
                                onPressed: _isLoadingMore
                                    ? null
                                    : () => _loadKendaraan(append: true),
                                child: Text(
                                  _isLoadingMore ? 'Memuat...' : 'Muat lebih banyak',
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

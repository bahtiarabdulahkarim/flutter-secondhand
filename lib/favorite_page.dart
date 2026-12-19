import 'package:flutter/material.dart';

import 'detail_page.dart';
import 'model/kendaraan_model.dart';
import 'services/api_service.dart';
import 'services/favorite_store.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

// Daftar kendaraan yang disimpan pengguna (wishlist)
class FavoritePage extends StatefulWidget {
  const FavoritePage({super.key, this.refreshToken = 0});

  final int refreshToken;

  @override
  State<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage> {
  List<Kendaraan> _items = [];
  bool _loading = true;
  String? _error;
  int _loadRequestId = 0;

  @override
  void initState() {
    super.initState();
    FavoriteStore.instance.ids.addListener(_onChanged);
    _load();
  }

  @override
  void didUpdateWidget(covariant FavoritePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load(showLoading: false);
      });
    }
  }

  @override
  void dispose() {
    FavoriteStore.instance.ids.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load({bool showLoading = true}) async {
    final requestId = ++_loadRequestId;

    setState(() {
      if (showLoading || _items.isEmpty) _loading = true;
      _error = null;
    });

    try {
      final response = await ApiService.instance.getWishlist();
      final List<dynamic> data = response.data['data'] ?? [];

      final items = <Kendaraan>[];

      for (final row in data) {
        final vehicle = (row as Map)['vehicles'];

        if (vehicle is Map) {
          items.add(Kendaraan.fromJson(Map<String, dynamic>.from(vehicle)));
        }
      }

      if (!mounted || requestId != _loadRequestId) return;

      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _loadRequestId) return;

      setState(() {
        _loading = false;
        _error = ApiService.errorMessage(error);
      });
    }
  }

  Future<void> _toggle(Kendaraan k) async {
    final id = k.id;
    if (id == null) return;

    final error = await FavoriteStore.instance.toggle(id);

    if (error != null && mounted) {
      showSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Unit yang baru dihapus dari favorit langsung hilang dari daftar
    final tampil = _items
        .where((k) => FavoriteStore.instance.contains(k.id))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Favorit')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Gagal memuat favorit',
              message: _error,
              action: FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
            )
          : tampil.isEmpty
          ? const EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'Belum ada favorit',
              message: 'Tekan ikon hati pada kendaraan untuk menyimpannya di sini.',
            )
          : RefreshIndicator(
              color: AppColors.gold,
              backgroundColor: AppColors.surfaceElevated,
              onRefresh: _load,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final margin = width < 700 ? 16.0 : 32.0;
                  final gap = width < 700 ? 12.0 : 20.0;
                  final columns = width >= 1100 ? 3 : (width >= 700 ? 2 : 1);
                  final colWidth = (width - margin * 2 - gap * (columns - 1)) / columns;
                  final textScale = MediaQuery.textScalerOf(context).scale(1);
                  final textScaleAllowance = ((textScale - 1) * 180)
                      .clamp(0.0, 120.0);
                  final cardHeight =
                      colWidth * 10 / 16 + 178 + textScaleAllowance;

                  return GridView.builder(
                    padding: EdgeInsets.fromLTRB(margin, 8, margin, 32),
                    itemCount: tampil.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      mainAxisExtent: cardHeight,
                    ),
                    itemBuilder: (context, index) {
                      final k = tampil[index];

                      return VehicleCard(
                        kendaraan: k,
                        favorit: true,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => DetailPage(kendaraan: k)),
                        ),
                        onFavorite: () => _toggle(k),
                      );
                    },
                  );
                },
              ),
            ),
    );
  }
}

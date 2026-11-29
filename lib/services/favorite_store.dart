import 'package:flutter/foundation.dart';

import 'api_service.dart';

// Daftar ID kendaraan favorit milik pengguna, dipakai bersama oleh beranda,
// detail, dan halaman favorit agar selalu sinkron.
class FavoriteStore {
  FavoriteStore._();

  static final FavoriteStore instance = FavoriteStore._();

  final ValueNotifier<Set<String>> ids = ValueNotifier<Set<String>>(<String>{});

  bool contains(String? id) => id != null && ids.value.contains(id);

  Future<void> load() async {
    try {
      final response = await ApiService.instance.getWishlistIds();
      final List<dynamic> data = response.data['data'] ?? [];

      ids.value = data.map((e) => e.toString()).toSet();
    } catch (_) {
      // Wishlist bersifat tambahan; gagal memuat tidak boleh mengganggu aplikasi
    }
  }

  // Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> toggle(String id) async {
    final wasFavorite = ids.value.contains(id);

    // Perbarui tampilan lebih dulu (optimistic)
    final updated = Set<String>.from(ids.value);

    if (wasFavorite) {
      updated.remove(id);
    } else {
      updated.add(id);
    }

    ids.value = updated;

    try {
      if (wasFavorite) {
        await ApiService.instance.removeWishlist(id);
      } else {
        await ApiService.instance.addWishlist(id);
      }

      return null;
    } catch (error) {
      // Kembalikan jika gagal
      final reverted = Set<String>.from(ids.value);

      if (wasFavorite) {
        reverted.add(id);
      } else {
        reverted.remove(id);
      }

      ids.value = reverted;

      return ApiService.errorMessage(error);
    }
  }

  void clear() => ids.value = <String>{};
}

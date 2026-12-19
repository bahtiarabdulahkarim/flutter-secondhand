import 'package:flutter/foundation.dart';

import 'api_service.dart';

// Daftar ID kendaraan favorit milik pengguna, dipakai bersama oleh beranda,
// detail, dan halaman favorit agar selalu sinkron.
class FavoriteStore {
  FavoriteStore._();

  static final FavoriteStore instance = FavoriteStore._();

  final ValueNotifier<Set<String>> ids = ValueNotifier<Set<String>>(<String>{});

  bool contains(String? id) => id != null && ids.value.contains(id);

  bool _isLoading = false;
  String? _loadError;
  int _revision = 0;
  int _pendingMutations = 0;

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  Future<void> load() async {
    if (_isLoading) return;

    _isLoading = true;
    _loadError = null;
    final loadRevision = _revision;

    try {
      final response = await ApiService.instance.getWishlistIds();
      final responseData = response.data;
      final rawData = responseData is Map ? responseData['data'] : null;

      if (rawData is! List) {
        throw const FormatException('Format data wishlist tidak valid.');
      }

      // Jangan biarkan respons lama menimpa perubahan favorit yang lebih baru.
      if (loadRevision == _revision && _pendingMutations == 0) {
        ids.value = rawData.map((e) => e.toString()).toSet();
      }
    } catch (error) {
      // Pertahankan data terakhir agar kegagalan jaringan tidak mengosongkan UI.
      _loadError = ApiService.errorMessage(error);
    } finally {
      _isLoading = false;
    }
  }

  // Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> toggle(String id) async {
    final wasFavorite = ids.value.contains(id);
    _revision++;
    _pendingMutations++;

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
    } finally {
      _pendingMutations--;
      _revision++;
    }
  }

  void clear() {
    _revision++;
    ids.value = <String>{};
  }
}

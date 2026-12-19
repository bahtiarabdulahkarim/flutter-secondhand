import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_service.dart';

// Daftar ID kendaraan favorit milik pengguna, dipakai bersama oleh beranda,
// detail, dan halaman favorit agar selalu sinkron.
class FavoriteStore {
  FavoriteStore._()
    : _loadWishlistIds = _loadFromApi,
      _addWishlist = _addToApi,
      _removeWishlist = _removeFromApi;

  FavoriteStore.forTesting({
    required Future<Set<String>> Function() loadWishlistIds,
    required Future<void> Function(String id) addWishlist,
    required Future<void> Function(String id) removeWishlist,
  }) : _loadWishlistIds = loadWishlistIds,
       _addWishlist = addWishlist,
       _removeWishlist = removeWishlist;

  static final FavoriteStore instance = FavoriteStore._();

  final Future<Set<String>> Function() _loadWishlistIds;
  final Future<void> Function(String id) _addWishlist;
  final Future<void> Function(String id) _removeWishlist;

  final ValueNotifier<Set<String>> ids = ValueNotifier<Set<String>>(<String>{});

  bool contains(String? id) => id != null && ids.value.contains(id);

  bool _isLoading = false;
  String? _loadError;
  int _revision = 0;
  int _loadRequestId = 0;
  int _sessionId = 0;
  int _pendingMutations = 0;
  Set<String> _confirmedIds = <String>{};
  final Map<String, int> _idRevisions = <String, int>{};
  Future<void> _mutationQueue = Future<void>.value();

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  static Future<Set<String>> _loadFromApi() async {
    final response = await ApiService.instance.getWishlistIds();
    final responseData = response.data;
    final rawData = responseData is Map ? responseData['data'] : null;

    if (rawData is! List) {
      throw const FormatException('Format data wishlist tidak valid.');
    }

    return rawData.map((e) => e.toString()).toSet();
  }

  static Future<void> _addToApi(String id) async {
    await ApiService.instance.addWishlist(id);
  }

  static Future<void> _removeFromApi(String id) async {
    await ApiService.instance.removeWishlist(id);
  }

  Future<void> load() async {
    if (_isLoading) return;

    _isLoading = true;
    _loadError = null;
    final requestId = ++_loadRequestId;
    final sessionId = _sessionId;
    var reloadAfterMutations = false;

    try {
      // Tunggu perubahan yang sudah diantrikan agar hasil GET tidak mendahului
      // perubahan yang sedang dikirim ke server.
      if (_pendingMutations > 0) {
        await _mutationQueue;
      }

      if (requestId != _loadRequestId || sessionId != _sessionId) return;

      final loadRevision = _revision;
      final loadedIds = await _loadWishlistIds();

      if (requestId != _loadRequestId || sessionId != _sessionId) return;

      if (loadRevision == _revision && _pendingMutations == 0) {
        _confirmedIds = Set<String>.from(loadedIds);
        ids.value = Set<String>.from(loadedIds);
      } else {
        // Ada perubahan baru saat GET berlangsung. Ulangi setelah antrean
        // mutasi selesai agar snapshot server yang dipakai tetap mutakhir.
        reloadAfterMutations = true;
      }
    } catch (error) {
      if (requestId == _loadRequestId && sessionId == _sessionId) {
        _loadError = ApiService.errorMessage(error);
      }
    } finally {
      if (requestId == _loadRequestId) {
        _isLoading = false;
      }
      if (reloadAfterMutations &&
          requestId == _loadRequestId &&
          sessionId == _sessionId) {
        unawaited(load());
      }
    }
  }

  // Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> toggle(String id) {
    final sessionId = _sessionId;
    final targetIsFavorite = !ids.value.contains(id);
    final operationRevision = (_idRevisions[id] ?? 0) + 1;
    _idRevisions[id] = operationRevision;
    _revision++;
    _pendingMutations++;

    // UI tetap responsif: perubahan ditampilkan secara optimistic.
    final updated = Set<String>.from(ids.value);
    if (targetIsFavorite) {
      updated.add(id);
    } else {
      updated.remove(id);
    }
    ids.value = updated;

    final completer = Completer<String?>();
    final operation = _mutationQueue.then((_) async {
      if (sessionId != _sessionId) {
        completer.complete(null);
        return;
      }

      try {
        if (targetIsFavorite) {
          await _addWishlist(id);
        } else {
          await _removeWishlist(id);
        }

        if (sessionId == _sessionId) {
          final confirmed = Set<String>.from(_confirmedIds);
          if (targetIsFavorite) {
            confirmed.add(id);
          } else {
            confirmed.remove(id);
          }
          _confirmedIds = confirmed;
        }
        completer.complete(null);
      } catch (error) {
        if (sessionId == _sessionId &&
            _idRevisions[id] == operationRevision) {
          // Pulihkan hanya ID ini ke kondisi server terakhir yang terkonfirmasi.
          // Perubahan optimistic untuk ID lain tidak ikut terhapus.
          final reverted = Set<String>.from(ids.value);
          if (_confirmedIds.contains(id)) {
            reverted.add(id);
          } else {
            reverted.remove(id);
          }
          ids.value = reverted;
        }
        completer.complete(
          sessionId == _sessionId ? ApiService.errorMessage(error) : null,
        );
      } finally {
        if (sessionId == _sessionId) {
          _pendingMutations--;
        }
      }
    });

    // Operasi di dalam antrean menangani error sendiri sehingga antrean tidak
    // terputus dan permintaan berikutnya tetap dapat diproses.
    _mutationQueue = operation;
    return completer.future;
  }

  void clear() {
    // Invalidasi GET dan mutasi milik sesi sebelumnya. Operasi yang sudah
    // dikirim mungkin tetap selesai di server, tetapi hasilnya tidak boleh
    // mengubah state sesi yang baru.
    _sessionId++;
    _loadRequestId++;
    _revision++;
    _isLoading = false;
    _loadError = null;
    _pendingMutations = 0;
    _idRevisions.clear();
    _confirmedIds = <String>{};
    ids.value = <String>{};
  }
}

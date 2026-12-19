import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_mobil_motor_bekas/model/kendaraan_model.dart';
import 'package:flutter_mobil_motor_bekas/services/session_service.dart';
import 'package:flutter_mobil_motor_bekas/services/favorite_store.dart';

void main() {
  group('Kendaraan.fromJson', () {
    test('membaca data kendaraan dan memilih gambar utama', () {
      final vehicle = Kendaraan.fromJson({
        'id': 10,
        'vehicle_code': 'SH-001',
        'title': 'Toyota Avanza G',
        'price': 125000000,
        'year': 2022,
        'transmission': 'Automatic',
        'mileage': 25000,
        'fuel_type': 'Bensin',
        'vehicle_condition': 'good',
        'status': 'available',
        'description': 'Kondisi terawat',
        'is_featured': true,
        'vehicle_models': {
          'id': 7,
          'model_name': 'Avanza G',
          'categories': {'id': 1, 'name': 'Mobil'},
          'brands': {'name': 'Toyota'},
        },
        'vehicle_images': [
          {
            'id': 1,
            'image_url': 'https://example.com/first.jpg',
            'is_primary': false,
          },
          {
            'id': 2,
            'image_url': 'https://example.com/primary.jpg',
            'is_primary': true,
          },
        ],
      });

      expect(vehicle.id, '10');
      expect(vehicle.kode, 'SH-001');
      expect(vehicle.nama, 'Toyota Avanza G');
      expect(vehicle.merek, 'Toyota');
      expect(vehicle.namaModel, 'Avanza G');
      expect(vehicle.kategori, 'Mobil');
      expect(vehicle.harga, 125000000);
      expect(vehicle.tahunAngka, 2022);
      expect(vehicle.kilometerAngka, 25000);
      expect(vehicle.gambar, 'https://example.com/primary.jpg');
      expect(vehicle.daftarGambar, hasLength(2));
      expect(vehicle.unggulan, isTrue);
      expect(vehicle.tersedia, isTrue);
    });

    test('mengabaikan payload gambar yang bukan daftar atau item bukan objek', () {
      final notAList = Kendaraan.fromJson({
        'title': 'Unit tanpa gambar',
        'price': 100000000,
        'year': 2020,
        'transmission': 'Manual',
        'mileage': 0,
        'fuel_type': 'Bensin',
        'vehicle_images': 'format-tidak-valid',
      });

      final mixedItems = Kendaraan.fromJson({
        'title': 'Unit dengan gambar valid',
        'price': 100000000,
        'year': 2020,
        'transmission': 'Manual',
        'mileage': 0,
        'fuel_type': 'Bensin',
        'vehicle_images': [
          null,
          'bukan-objek',
          {'id': 3, 'image_url': 'https://example.com/valid.jpg'},
        ],
      });

      expect(notAList.daftarGambar, isEmpty);
      expect(notAList.gambar, isEmpty);
      expect(mixedItems.daftarGambar, hasLength(1));
      expect(mixedItems.gambar, 'https://example.com/valid.jpg');
    });

    test('menggunakan nilai bawaan saat relasi opsional tidak tersedia', () {
      final vehicle = Kendaraan.fromJson({
        'title': 'Unit sederhana',
        'price': 0,
        'year': null,
        'transmission': null,
        'mileage': null,
        'fuel_type': null,
      });

      expect(vehicle.nama, 'Unit sederhana');
      expect(vehicle.merek, '-');
      expect(vehicle.kategori, '-');
      expect(vehicle.tahun, '-');
      expect(vehicle.kilometerAngka, 0);
      expect(vehicle.daftarGambar, isEmpty);
      expect(vehicle.gambar, isEmpty);
    });

    test('membaca harga Decimal dari format objek backend', () {
      final vehicle = Kendaraan.fromJson({
        'title': 'Unit Decimal',
        'price': {'s': 1, 'e': 6, 'd': [1, 2345678]},
        'year': 2021,
        'transmission': 'Manual',
        'mileage': 1000,
        'fuel_type': 'Bensin',
      });

      expect(vehicle.harga, 1234568);
    });
  });

  group('format dan label kendaraan', () {
    test('memformat angka dengan pemisah ribuan Indonesia', () {
      expect(formatAngka(0), '0');
      expect(formatAngka(1250000), '1.250.000');
    });

    test('mengubah kode kondisi dan status menjadi label', () {
      expect(kondisiLabelOf('excellent'), 'Sangat Baik');
      expect(kondisiLabelOf('needs_repair'), 'Perlu Perbaikan');
      expect(statusLabelOf('available'), 'Tersedia');
      expect(statusLabelOf('sold'), 'Terjual');
    });
  });

  group('SessionUser role', () {
    test('mengenali owner dan admin sebagai staff', () {
      final owner = SessionUser.fromJson({
        'id': 1,
        'full_name': 'Pemilik',
        'roles': ['owner'],
      });
      final admin = SessionUser.fromJson({
        'id': 2,
        'full_name': 'Admin',
        'roles': ['admin'],
      });

      expect(owner.isOwner, isTrue);
      expect(owner.isStaff, isTrue);
      expect(owner.roleLabel, 'Owner');
      expect(admin.isAdmin, isTrue);
      expect(admin.isStaff, isTrue);
      expect(admin.roleLabel, 'Admin');
    });

    test('pengguna tanpa role staff tetap menjadi pelanggan', () {
      final customer = SessionUser.fromJson({
        'id': 3,
        'full_name': 'Pelanggan',
        'roles': ['user'],
      });

      expect(customer.isOwner, isFalse);
      expect(customer.isAdmin, isFalse);
      expect(customer.isStaff, isFalse);
      expect(customer.roleLabel, 'Pelanggan');
    });

    test('format roles tidak valid diperlakukan sebagai tanpa role', () {
      final user = SessionUser.fromJson({
        'id': 4,
        'full_name': 'Pengguna',
        'roles': 'admin',
      });

      expect(user.roles, isEmpty);
      expect(user.isStaff, isFalse);
    });
  });

  group('FavoriteStore', () {
    test('mengantre toggle kendaraan yang sama sesuai urutan tekan', () async {
      final firstRequest = Completer<void>();
      final calls = <String>[];
      final store = FavoriteStore.forTesting(
        loadWishlistIds: () async => <String>{},
        addWishlist: (id) {
          calls.add('add:$id');
          return firstRequest.future;
        },
        removeWishlist: (id) async {
          calls.add('remove:$id');
        },
      );

      final firstToggle = store.toggle('car-1');
      expect(store.contains('car-1'), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(calls, ['add:car-1']);

      final secondToggle = store.toggle('car-1');
      expect(store.contains('car-1'), isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(calls, ['add:car-1']);

      firstRequest.complete();
      expect(await firstToggle, isNull);
      expect(await secondToggle, isNull);
      expect(calls, ['add:car-1', 'remove:car-1']);
      expect(store.contains('car-1'), isFalse);
    });

    test('kegagalan mengembalikan ID ke status terkonfirmasi tanpa menghapus ID lain', () async {
      final calls = <String>[];
      final store = FavoriteStore.forTesting(
        loadWishlistIds: () async => <String>{'car-1'},
        addWishlist: (id) async {
          calls.add('add:$id');
        },
        removeWishlist: (id) async {
          calls.add('remove:$id');
          throw StateError('server menolak perubahan');
        },
      );

      await store.load();
      final remove = store.toggle('car-1');
      final add = store.toggle('car-2');

      final removeError = await remove;
      final addError = await add;

      expect(removeError, contains('server menolak perubahan'));
      expect(addError, isNull);
      expect(calls, ['remove:car-1', 'add:car-2']);
      expect(store.ids.value, {'car-1', 'car-2'});
    });

    test('clear mengisolasi sesi baru dari mutasi sesi sebelumnya', () async {
      final oldRequest = Completer<void>();
      final calls = <String>[];
      final store = FavoriteStore.forTesting(
        loadWishlistIds: () async => <String>{},
        addWishlist: (id) {
          calls.add('add:$id');
          return id == 'old-car' ? oldRequest.future : Future<void>.value();
        },
        removeWishlist: (id) async {
          calls.add('remove:$id');
        },
      );

      final oldToggle = store.toggle('old-car');
      await Future<void>.delayed(Duration.zero);
      expect(calls, ['add:old-car']);

      store.clear();
      expect(store.ids.value, isEmpty);

      final newToggle = store.toggle('new-car');
      oldRequest.complete();

      expect(await oldToggle, isNull);
      expect(await newToggle, isNull);
      expect(calls, ['add:old-car', 'add:new-car']);
      expect(store.ids.value, {'new-car'});
    });

    test('respons load dari sesi lama tidak mengisi favorit sesi baru', () async {
      final oldLoad = Completer<Set<String>>();
      var loadCount = 0;
      final store = FavoriteStore.forTesting(
        loadWishlistIds: () {
          loadCount++;
          return loadCount == 1
              ? oldLoad.future
              : Future<Set<String>>.value({'new-car'});
        },
        addWishlist: (id) async {},
        removeWishlist: (id) async {},
      );

      final firstLoad = store.load();
      store.clear();
      await store.load();
      oldLoad.complete({'old-car'});
      await firstLoad;

      expect(store.ids.value, {'new-car'});
    });
  });

}

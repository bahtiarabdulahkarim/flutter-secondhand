int _parsePrice(dynamic rawPrice) {
  if (rawPrice is num) return rawPrice.round();

  if (rawPrice is String) {
    return double.tryParse(rawPrice)?.round() ?? 0;
  }

  // Beberapa endpoint mengirim Decimal sebagai {s, e, d}.
  // Digit disimpan dalam kelompok basis 10^7.
  if (rawPrice is Map) {
    final digits = rawPrice['d'];
    final exponent = int.tryParse(rawPrice['e']?.toString() ?? '');
    final sign = int.tryParse(rawPrice['s']?.toString() ?? '');

    if (digits is! List || digits.isEmpty || exponent == null || sign == null) {
      return 0;
    }

    final chunks = <String>[];
    for (var i = 0; i < digits.length; i++) {
      final chunk = int.tryParse(digits[i]?.toString() ?? '');
      if (chunk == null || chunk < 0 || chunk >= 10000000) return 0;
      chunks.add(i == 0 ? chunk.toString() : chunk.toString().padLeft(7, '0'));
    }

    final coefficient = chunks.join();
    final scale = exponent - (coefficient.length - 1);
    String value;

    if (scale >= 0) {
      value = coefficient + ('0' * scale);
    } else {
      final decimalPosition = coefficient.length + scale;
      if (decimalPosition > 0) {
        value =
            '${coefficient.substring(0, decimalPosition)}.'
            '${coefficient.substring(decimalPosition)}';
      } else {
        value = '0.${'0' * -decimalPosition}$coefficient';
      }
    }

    final parsed = double.tryParse(sign < 0 ? '-$value' : value);
    return parsed?.round() ?? 0;
  }

  return 0;
}

class VehicleImage {
  final String id;
  final String url;
  final bool isPrimary;

  const VehicleImage({
    required this.id,
    required this.url,
    required this.isPrimary,
  });

  factory VehicleImage.fromJson(Map<String, dynamic> json) {
    return VehicleImage(
      id: json['id']?.toString() ?? '',
      url: json['image_url']?.toString() ?? '',
      isPrimary: json['is_primary'] == true,
    );
  }
}

class Kendaraan {
  final String? id;
  final String kode;
  final String nama;
  final String kategori;
  final int kategoriId;
  final String merek;
  final String modelId;
  final String namaModel;
  final int harga;
  final int tahunAngka;
  final String tahun;
  final String transmisi;
  final int kilometerAngka;
  final String kilometer;
  final String bahanBakar;
  final String warna;
  final int kapasitasMesin;
  final String kondisi;
  final String status;
  final String gambar;
  final List<VehicleImage> daftarGambar;
  final String deskripsi;
  final bool unggulan;

  // Hanya terisi untuk admin/owner (disembunyikan backend untuk publik)
  final String nomorMesin;
  final String nomorRangka;
  final String platNomor;

  const Kendaraan({
    this.id,
    this.kode = '',
    required this.nama,
    required this.kategori,
    this.kategoriId = 0,
    this.merek = '-',
    this.modelId = '',
    this.namaModel = '',
    required this.harga,
    required this.tahun,
    this.tahunAngka = 0,
    required this.transmisi,
    required this.kilometer,
    this.kilometerAngka = 0,
    required this.bahanBakar,
    this.warna = '',
    this.kapasitasMesin = 0,
    this.kondisi = 'good',
    this.status = 'available',
    required this.gambar,
    this.daftarGambar = const [],
    required this.deskripsi,
    this.unggulan = false,
    this.nomorMesin = '',
    this.nomorRangka = '',
    this.platNomor = '',
  });

  // Mengubah JSON dari Express API menjadi objek Kendaraan.
  factory Kendaraan.fromJson(Map<String, dynamic> json) {
    final model = json['vehicle_models'] is Map
        ? Map<String, dynamic>.from(json['vehicle_models'] as Map)
        : <String, dynamic>{};
    final category = model['categories'] is Map
        ? Map<String, dynamic>.from(model['categories'] as Map)
        : <String, dynamic>{};
    final brand = model['brands'] is Map
        ? Map<String, dynamic>.from(model['brands'] as Map)
        : <String, dynamic>{};

    // Respons API yang tidak memiliki daftar gambar atau berisi item
    // yang tidak valid tidak boleh membuat seluruh data kendaraan gagal dibaca.
    final rawImages = json['vehicle_images'];
    final images = rawImages is List
        ? rawImages
            .whereType<Map>()
            .map(
              (item) => VehicleImage.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .where((image) => image.url.isNotEmpty)
            .toList()
        : <VehicleImage>[];

    String imageUrl = '';

    if (images.isNotEmpty) {
      final primary = images.where((image) => image.isPrimary);
      imageUrl = primary.isNotEmpty ? primary.first.url : images.first.url;
    }

    final mileage = int.tryParse(json['mileage']?.toString() ?? '') ?? 0;
    final price = _parsePrice(json['price']);
    final year = int.tryParse(json['year']?.toString() ?? '') ?? 0;

    return Kendaraan(
      id: json['id']?.toString(),
      kode: json['vehicle_code']?.toString() ?? '',
      nama: json['title']?.toString() ?? '-',
      kategori: category['name']?.toString() ?? '-',
      kategoriId: int.tryParse(category['id']?.toString() ?? '') ?? 0,
      merek: brand['name']?.toString() ?? '-',
      modelId: (model['id'] ?? json['model_id'])?.toString() ?? '',
      namaModel: model['model_name']?.toString() ?? '',
      harga: price,
      tahun: year == 0 ? '-' : year.toString(),
      tahunAngka: year,
      transmisi: json['transmission']?.toString() ?? '-',
      kilometer: '${formatAngka(mileage)} km',
      kilometerAngka: mileage,
      bahanBakar: json['fuel_type']?.toString() ?? '-',
      warna: json['color']?.toString() ?? '',
      kapasitasMesin:
          int.tryParse(json['engine_capacity']?.toString() ?? '') ?? 0,
      kondisi: json['vehicle_condition']?.toString() ?? 'good',
      status: json['status']?.toString() ?? 'available',
      gambar: imageUrl,
      daftarGambar: images,
      deskripsi: json['description']?.toString() ?? '',
      unggulan: json['is_featured'] == true,
      nomorMesin: json['engine_number']?.toString() ?? '',
      nomorRangka: json['chassis_number']?.toString() ?? '',
      platNomor: json['license_plate']?.toString() ?? '',
    );
  }

  String get hargaFormat => 'Rp ${formatAngka(harga)}';

  String get kondisiLabel => kondisiLabelOf(kondisi);

  String get statusLabel => statusLabelOf(status);

  bool get tersedia => status == 'available';
}

// Daftar nilai yang diterima backend
const List<String> kKondisiKendaraan = [
  'excellent',
  'good',
  'fair',
  'needs_repair',
];

String kondisiLabelOf(String value) {
  switch (value) {
    case 'excellent':
      return 'Sangat Baik';
    case 'good':
      return 'Baik';
    case 'fair':
      return 'Cukup';
    case 'needs_repair':
      return 'Perlu Perbaikan';
    default:
      return value;
  }
}

String statusLabelOf(String value) {
  switch (value) {
    case 'available':
      return 'Tersedia';
    case 'reserved':
      return 'Dipesan';
    case 'sold':
      return 'Terjual';
    default:
      return value;
  }
}

// Format angka dengan pemisah ribuan (titik).
String formatAngka(int value) {
  final text = value.toString();
  final buffer = StringBuffer();

  for (int i = 0; i < text.length; i++) {
    buffer.write(text[i]);

    final remaining = text.length - i - 1;

    if (remaining > 0 && remaining % 3 == 0) {
      buffer.write('.');
    }
  }

  return buffer.toString();
}

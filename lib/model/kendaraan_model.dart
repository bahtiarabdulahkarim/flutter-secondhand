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

    final rawImages = (json['vehicle_images'] as List<dynamic>?) ?? [];

    final images = rawImages
        .map((item) => VehicleImage.fromJson(Map<String, dynamic>.from(item as Map)))
        .where((image) => image.url.isNotEmpty)
        .toList();

    String imageUrl = '';

    if (images.isNotEmpty) {
      final primary = images.where((image) => image.isPrimary);
      imageUrl = primary.isNotEmpty ? primary.first.url : images.first.url;
    }

    final mileage = int.tryParse(json['mileage']?.toString() ?? '') ?? 0;
    final price = double.tryParse(json['price']?.toString() ?? '')?.round() ?? 0;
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

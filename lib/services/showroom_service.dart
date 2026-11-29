import 'api_service.dart';

// Data showroom dari backend (GET /api/v1/showroom, publik).
// Jika belum diisi admin / gagal dimuat, nilai bawaan dipakai.
class ShowroomInfo {
  final String name;
  final String tagline;
  final String description;
  final String address;
  final String phone;
  final String email;
  final String whatsapp;
  final List<String> openingHours;

  const ShowroomInfo({
    this.name = 'SECONDHAND',
    this.tagline = 'DRIVE BETTER, BUY SMARTER.',
    this.description =
        'SECONDHAND adalah showroom mobil dan motor bekas yang menghadirkan '
        'unit pilihan dengan informasi yang jelas. Telusuri koleksi, jadwalkan '
        'test drive, dan konsultasikan kebutuhan Anda langsung dengan tim kami '
        'melalui aplikasi.',
    this.address = '',
    this.phone = '',
    this.email = '',
    this.whatsapp = '',
    this.openingHours = const [],
  });

  static const ShowroomInfo fallback = ShowroomInfo();

  bool get hasContact =>
      address.isNotEmpty ||
      phone.isNotEmpty ||
      email.isNotEmpty ||
      whatsapp.isNotEmpty ||
      openingHours.isNotEmpty;

  static String _text(dynamic value) => value?.toString().trim() ?? '';

  static List<String> _hours(dynamic value) {
    if (value is Map) {
      return value.entries
          .map((e) => '${e.key}: ${e.value}')
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }

    if (value is List) {
      return value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }

    if (value is String && value.trim().isNotEmpty) return [value.trim()];

    return const [];
  }

  factory ShowroomInfo.fromJson(Map<String, dynamic> json) {
    final name = _text(json['showroom_name']);
    final description = _text(json['description']);

    return ShowroomInfo(
      name: name.isEmpty ? fallback.name : name,
      description: description.isEmpty ? fallback.description : description,
      address: _text(json['address']),
      phone: _text(json['phone']),
      email: _text(json['email']),
      whatsapp: _text(json['whatsapp_number']),
      openingHours: _hours(json['opening_hours']),
    );
  }

  static Future<ShowroomInfo> load() async {
    try {
      final response = await ApiService.instance.dio.get('/api/v1/showroom');
      final data = response.data['data'];

      if (data is Map) {
        return ShowroomInfo.fromJson(Map<String, dynamic>.from(data));
      }
    } catch (_) {
      // Showroom belum diatur atau server tidak terjangkau: pakai bawaan
    }

    return fallback;
  }
}

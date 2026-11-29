import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

// Central HTTP client for SecondHand Express API.
class ApiService {
  ApiService._() {
    dio = Dio(
      BaseOptions(
        // Flutter Web: http://127.0.0.1:3000
        // Android Emulator: http://10.0.2.2:3000
        baseUrl: const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'https://flutter-secondhand-production.up.railway.app/',
        ),
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final user = FirebaseAuth.instance.currentUser;

            if (user != null) {
              final token = await user.getIdToken();

              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            }

            handler.next(options);
          } catch (error) {
            handler.reject(
              DioException(
                requestOptions: options,
                error: error,
                message: 'Gagal mengambil Firebase ID Token.',
              ),
            );
          }
        },
      ),
    );
  }

  static final ApiService instance = ApiService._();

  late final Dio dio;

  // Mengubah error Dio menjadi pesan yang mudah dibaca pengguna.
  static String errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Koneksi ke server timeout. Coba lagi.';
        case DioExceptionType.connectionError:
          return 'Tidak dapat terhubung ke server.';
        default:
          return error.message ?? 'Terjadi kesalahan jaringan.';
      }
    }

    return error.toString();
  }

  // ---------------- AUTH & PROFIL ----------------

  // POST /api/v1/auth/sync
  Future<Response<dynamic>> syncAuth() => dio.post('/api/v1/auth/sync');

  // GET /api/v1/me
  Future<Response<dynamic>> getProfile() => dio.get('/api/v1/me');

  // Mengambil Firebase ID Token untuk testing API
  Future<String?> getFirebaseToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return null;
    }

    return await user.getIdToken(true);
  }

  // ---------------- KENDARAAN ----------------

  // GET /api/v1/vehicles  (status hanya berlaku untuk admin/owner)
  Future<Response<dynamic>> getVehicles({
    int page = 1,
    int limit = 50,
    String? search,
    String? category,
    String? status,
    String? sort,
  }) {
    return dio.get(
      '/api/v1/vehicles',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (search != null && search.isNotEmpty) 'search': search,
        if (category != null && category.isNotEmpty) 'category': category,
        if (status != null && status.isNotEmpty) 'status': status,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
      },
    );
  }

  Future<Response<dynamic>> getVehicle(String id) =>
      dio.get('/api/v1/vehicles/$id');

  Future<Response<dynamic>> createVehicle(Map<String, dynamic> body) =>
      dio.post('/api/v1/vehicles', data: body);

  Future<Response<dynamic>> updateVehicle(
    String id,
    Map<String, dynamic> body,
  ) => dio.patch('/api/v1/vehicles/$id', data: body);

  Future<Response<dynamic>> deleteVehicle(String id) =>
      dio.delete('/api/v1/vehicles/$id');

  // POST /api/v1/vehicles/:id/images/upload  (field "images", maks 10)
  Future<Response<dynamic>> uploadVehicleImages(
    String vehicleId,
    List<XFile> files,
  ) async {
    final parts = <MultipartFile>[];

    for (final file in files) {
      final bytes = await file.readAsBytes();
      parts.add(MultipartFile.fromBytes(bytes, filename: file.name));
    }

    final form = FormData.fromMap({'images': parts});

    return dio.post(
      '/api/v1/vehicles/$vehicleId/images/upload',
      data: form,
      options: Options(contentType: 'multipart/form-data'),
    );
  }

  Future<Response<dynamic>> setPrimaryImage(String imageId) =>
      dio.patch('/api/v1/vehicle-images/$imageId', data: {'is_primary': true});

  Future<Response<dynamic>> deleteVehicleImage(String imageId) =>
      dio.delete('/api/v1/vehicle-images/$imageId');

  // ---------------- KATALOG ----------------

  Future<Response<dynamic>> getCategories() => dio.get('/api/v1/categories');

  Future<Response<dynamic>> getBrands() => dio.get('/api/v1/brands');

  // Filter kategori dilakukan di sisi aplikasi (berdasarkan categories.id)
  Future<Response<dynamic>> getModels({String? brandId}) {
    return dio.get(
      '/api/v1/models',
      queryParameters: {'limit': 100, if (brandId != null) 'brandId': brandId},
    );
  }

  Future<Response<dynamic>> createBrand(String name) =>
      dio.post('/api/v1/brands', data: {'name': name});

  Future<Response<dynamic>> createModel({
    required String brandId,
    required int categoryId,
    required String modelName,
  }) {
    return dio.post(
      '/api/v1/models',
      data: {
        'brand_id': brandId,
        'category_id': categoryId,
        'model_name': modelName,
      },
    );
  }

  // ---------------- WISHLIST ----------------

  Future<Response<dynamic>> getWishlistIds() =>
      dio.get('/api/v1/me/wishlist/ids');

  Future<Response<dynamic>> getWishlist() =>
      dio.get('/api/v1/me/wishlist', queryParameters: {'limit': 50});

  Future<Response<dynamic>> addWishlist(String vehicleId) =>
      dio.post('/api/v1/me/wishlist', data: {'vehicle_id': vehicleId});

  Future<Response<dynamic>> removeWishlist(String vehicleId) =>
      dio.delete('/api/v1/me/wishlist/$vehicleId');

  // ---------------- NOTIFIKASI ----------------

  Future<Response<dynamic>> getNotifications({int page = 1}) => dio.get(
    '/api/v1/notifications',
    queryParameters: {'page': page, 'limit': 30},
  );

  Future<Response<dynamic>> getUnreadNotificationCount() =>
      dio.get('/api/v1/notifications/unread-count');

  Future<Response<dynamic>> markNotificationRead(String id) =>
      dio.patch('/api/v1/notifications/$id/read');

  Future<Response<dynamic>> markAllNotificationsRead() =>
      dio.patch('/api/v1/notifications/read-all');

  // ---------------- TEST DRIVE ----------------

  Future<Response<dynamic>> getTestDrives({String? status}) {
    return dio.get(
      '/api/v1/test-drives',
      queryParameters: {
        'limit': 100,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
  }

  // Tanggal: YYYY-MM-DD, jam: HH:mm
  Future<Response<dynamic>> createTestDrive({
    required String vehicleId,
    required String date,
    required String startTime,
    required String endTime,
    String? notes,
  }) {
    return dio.post(
      '/api/v1/test-drives',
      data: {
        'vehicle_id': vehicleId,
        'scheduled_date': date,
        'start_time': startTime,
        'end_time': endTime,
        if (notes != null && notes.isNotEmpty) 'customer_notes': notes,
      },
    );
  }

  Future<Response<dynamic>> updateTestDriveStatus(
    String id,
    String status, {
    String? adminNotes,
  }) {
    return dio.patch(
      '/api/v1/test-drives/$id/status',
      data: {
        'status': status,
        if (adminNotes != null && adminNotes.isNotEmpty)
          'admin_notes': adminNotes,
      },
    );
  }

  // ---------------- CHAT (REST + polling) ----------------

  // Customer: ambil/buat percakapan. Staff: kirim customerId.
  Future<Response<dynamic>> openConversation({String? customerId}) {
    return dio.post(
      '/api/v1/chat/conversations',
      data: {if (customerId != null) 'customer_id': customerId},
    );
  }

  Future<Response<dynamic>> getConversations({bool archived = false}) {
    return dio.get(
      '/api/v1/chat/conversations',
      queryParameters: {'limit': 50, if (archived) 'archived': 'true'},
    );
  }

  Future<Response<dynamic>> getChatUnreadCount() =>
      dio.get('/api/v1/chat/unread-count');

  Future<Response<dynamic>> getMessages(
    String conversationId, {
    String? afterId,
    String? beforeId,
    int limit = 30,
  }) {
    return dio.get(
      '/api/v1/chat/conversations/$conversationId/messages',
      queryParameters: {
        'limit': limit,
        if (afterId != null) 'after_id': afterId,
        if (beforeId != null) 'before_id': beforeId,
      },
    );
  }

  Future<Response<dynamic>> sendMessage(String conversationId, String text) {
    return dio.post(
      '/api/v1/chat/conversations/$conversationId/messages',
      data: {'message_content': text},
    );
  }

  Future<Response<dynamic>> sendImageMessage(
    String conversationId,
    XFile file, {
    String? caption,
  }) async {
    final bytes = await file.readAsBytes();

    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: file.name),
      if (caption != null && caption.isNotEmpty) 'caption': caption,
    });

    return dio.post(
      '/api/v1/chat/conversations/$conversationId/messages/image',
      data: form,
      options: Options(contentType: 'multipart/form-data'),
    );
  }

  Future<Response<dynamic>> markConversationRead(String conversationId) =>
      dio.patch('/api/v1/chat/conversations/$conversationId/read');

  Future<Response<dynamic>> deleteMessage(String messageId) =>
      dio.delete('/api/v1/chat/messages/$messageId');

  // ---------------- MANAJEMEN USER (admin / owner) ----------------

  Future<Response<dynamic>> getUsers({String? search}) {
    return dio.get(
      '/api/v1/users',
      queryParameters: {
        'limit': 100,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
  }

  // Owner saja
  Future<Response<dynamic>> setUserRoles(String id, List<String> roles) =>
      dio.put('/api/v1/users/$id/roles', data: {'roles': roles});

  // Owner saja
  Future<Response<dynamic>> setUserActive(String id, bool active) =>
      dio.patch('/api/v1/users/$id/status', data: {'is_active': active});
}

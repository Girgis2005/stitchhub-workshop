import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import 'offline_service.dart';

class ApiService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  static Map<String, String> _headers({String? token, bool json = true}) {
    final headers = <String, String>{
      'ngrok-skip-browser-warning': 'true',
    };
    if (json) headers['Content-Type'] = 'application/json';
    if (token != null) headers['Authorization'] = 'Bearer $token';
    return headers;
  }

  /// Build a proper URI with encoded query parameters
  static Uri _buildUri(String path, {Map<String, String>? queryParams}) {
    final base = Uri.parse('$baseUrl$path');
    if (queryParams == null || queryParams.isEmpty) return base;
    return base.replace(queryParameters: queryParams);
  }

  /// Get MIME type from file extension
  static MediaType? _getMediaType(String filePath) {
    final ext = filePath.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return MediaType('image', 'jpeg');
      case 'png':
        return MediaType('image', 'png');
      case 'gif':
        return MediaType('image', 'gif');
      case 'webp':
        return MediaType('image', 'webp');
      case 'heic':
        return MediaType('image', 'heic');
      default:
        return MediaType('image', 'jpeg');
    }
  }

  /// Helper: try online call first, fall back to cached data on failure
  static Future<Map<String, dynamic>> _withOfflineFallback({
    required Future<Map<String, dynamic>> Function() onlineCall,
    required Future<Map<String, dynamic>> Function() offlineCall,
    Future<void> Function(Map<String, dynamic> result)? cacheOnSuccess,
  }) async {
    try {
      final result = await onlineCall();
      // Cache the successful result in the background
      if (cacheOnSuccess != null) {
        try {
          await cacheOnSuccess(result);
        } catch (_) {
          // Caching failure should not affect the response
        }
      }
      return result;
    } catch (e) {
      // Network error - return cached data
      try {
        return await offlineCall();
      } catch (_) {
        // No cached data available either - rethrow original error
        rethrow;
      }
    }
  }

  /// Helper: queue a write operation when offline
  static Future<Map<String, dynamic>> _withOfflineQueue({
    required Future<Map<String, dynamic>> Function() onlineCall,
    required String type,
    required String action,
    required Map<String, dynamic> data,
    required String endpoint,
    required String method,
  }) async {
    try {
      return await onlineCall();
    } catch (e) {
      // Queue the change for later sync
      await OfflineService.queueChange(
        type: type,
        action: action,
        data: data,
        endpoint: endpoint,
        method: method,
      );
      return {'success': true, 'offline': true, 'message': 'Queued for sync'};
    }
  }

  // FCM Token
  static Future<Map<String, dynamic>> saveFCMToken(String fcmToken) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/api/fcm-token'),
      headers: _headers(token: token),
      body: jsonEncode({'token': fcmToken}),
    );
    return jsonDecode(response.body);
  }

  // Auth
  static Future<Map<String, dynamic>> login(String emailOrPhone, String password, {bool rememberMe = false}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/login'),
      headers: _headers(),
      body: jsonEncode({
        'emailOrPhone': emailOrPhone,
        'password': password,
        'rememberMe': rememberMe,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> signup(String email, String username, String password, {String? phone}) async {
    final body = <String, dynamic>{
      'email': email,
      'username': username,
      'password': password,
    };
    if (phone != null && phone.isNotEmpty) body['phone'] = phone;

    final response = await http.post(
      Uri.parse('$baseUrl/api/signup'),
      headers: _headers(),
      body: jsonEncode(body),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> verifyEmail(String email, String code) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/verify-email'),
      headers: _headers(),
      body: jsonEncode({'email': email, 'code': code}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> resendCode(String email) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/resend-code'),
      headers: _headers(),
      body: jsonEncode({'email': email}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> forgotPassword(String emailOrPhone) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/forgot-password'),
      headers: _headers(),
      body: jsonEncode({'emailOrPhone': emailOrPhone}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> resetPassword(String emailOrPhone, String code, String newPassword) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/reset-password'),
      headers: _headers(),
      body: jsonEncode({
        'emailOrPhone': emailOrPhone,
        'code': code,
        'newPassword': newPassword,
      }),
    );
    return jsonDecode(response.body);
  }

  // Profile - with offline fallback
  static Future<Map<String, dynamic>> getProfile() async {
    return _withOfflineFallback(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.get(
          Uri.parse('$baseUrl/api/profile'),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      offlineCall: () async {
        final cached = await OfflineService.getCachedProfile();
        if (cached != null) return cached;
        return {'user': null, 'offline': true};
      },
      cacheOnSuccess: (result) async {
        await OfflineService.cacheProfile(result);
      },
    );
  }

  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.put(
          Uri.parse('$baseUrl/api/profile'),
          headers: _headers(token: token),
          body: jsonEncode(data),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'profile',
      action: 'update',
      data: data,
      endpoint: '/api/profile',
      method: 'PUT',
    );
  }

  // Stats - with offline fallback
  static Future<Map<String, dynamic>> getStats() async {
    return _withOfflineFallback(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.get(
          Uri.parse('$baseUrl/api/stats'),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      offlineCall: () async {
        final cached = await OfflineService.getCachedStats();
        if (cached != null) return cached;
        return {'stats': {}, 'offline': true};
      },
      cacheOnSuccess: (result) async {
        await OfflineService.cacheStats(result);
      },
    );
  }

  // Clients - with offline fallback
  static Future<Map<String, dynamic>> getClients({String? search}) async {
    return _withOfflineFallback(
      onlineCall: () async {
        final token = await getToken();
        final params = <String, String>{};
        if (search != null && search.isNotEmpty) params['search'] = search;
        final response = await http.get(
          _buildUri('/api/clients', queryParams: params.isNotEmpty ? params : null),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      offlineCall: () async {
        final cached = await OfflineService.getCachedClients(search: search);
        return {'clients': cached, 'offline': true};
      },
      cacheOnSuccess: (result) async {
        final clients = result['clients'];
        if (clients is List) {
          await OfflineService.cacheClients(clients);
        }
      },
    );
  }

  static Future<Map<String, dynamic>> getClient(int id) async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/clients/$id'),
      headers: _headers(token: token),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> addClient(Map<String, dynamic> data) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.post(
          Uri.parse('$baseUrl/api/clients'),
          headers: _headers(token: token),
          body: jsonEncode(data),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'client',
      action: 'add',
      data: data,
      endpoint: '/api/clients',
      method: 'POST',
    );
  }

  static Future<Map<String, dynamic>> updateClient(int id, Map<String, dynamic> data) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.put(
          Uri.parse('$baseUrl/api/clients/$id'),
          headers: _headers(token: token),
          body: jsonEncode(data),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'client',
      action: 'update',
      data: data,
      endpoint: '/api/clients/$id',
      method: 'PUT',
    );
  }

  static Future<Map<String, dynamic>> deleteClient(int id) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.delete(
          Uri.parse('$baseUrl/api/clients/$id'),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'client',
      action: 'delete',
      data: {'id': id},
      endpoint: '/api/clients/$id',
      method: 'DELETE',
    );
  }

  // Places - with offline fallback
  static Future<Map<String, dynamic>> getPlaces({String? search}) async {
    return _withOfflineFallback(
      onlineCall: () async {
        final token = await getToken();
        final params = <String, String>{};
        if (search != null && search.isNotEmpty) params['search'] = search;
        final response = await http.get(
          _buildUri('/api/places', queryParams: params.isNotEmpty ? params : null),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      offlineCall: () async {
        final cached = await OfflineService.getCachedPlaces(search: search);
        return {'places': cached, 'offline': true};
      },
      cacheOnSuccess: (result) async {
        final places = result['places'];
        if (places is List) {
          await OfflineService.cachePlaces(places);
        }
      },
    );
  }

  static Future<Map<String, dynamic>> getPlace(int id) async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/places/$id'),
      headers: _headers(token: token),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> addPlace(Map<String, dynamic> data) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.post(
          Uri.parse('$baseUrl/api/places'),
          headers: _headers(token: token),
          body: jsonEncode(data),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'place',
      action: 'add',
      data: data,
      endpoint: '/api/places',
      method: 'POST',
    );
  }

  static Future<Map<String, dynamic>> updatePlace(int id, Map<String, dynamic> data) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.put(
          Uri.parse('$baseUrl/api/places/$id'),
          headers: _headers(token: token),
          body: jsonEncode(data),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'place',
      action: 'update',
      data: data,
      endpoint: '/api/places/$id',
      method: 'PUT',
    );
  }

  static Future<Map<String, dynamic>> deletePlace(int id) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.delete(
          Uri.parse('$baseUrl/api/places/$id'),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'place',
      action: 'delete',
      data: {'id': id},
      endpoint: '/api/places/$id',
      method: 'DELETE',
    );
  }

  // Categories - with offline fallback
  static Future<Map<String, dynamic>> getCategories() async {
    return _withOfflineFallback(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.get(
          Uri.parse('$baseUrl/api/categories'),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      offlineCall: () async {
        final cached = await OfflineService.getCachedCategories();
        return {'categories': cached, 'offline': true};
      },
      cacheOnSuccess: (result) async {
        final categories = result['categories'];
        if (categories is List) {
          await OfflineService.cacheCategories(categories);
        }
      },
    );
  }

  static Future<Map<String, dynamic>> addCategory(Map<String, dynamic> data) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.post(
          Uri.parse('$baseUrl/api/categories'),
          headers: _headers(token: token),
          body: jsonEncode(data),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'category',
      action: 'add',
      data: data,
      endpoint: '/api/categories',
      method: 'POST',
    );
  }

  static Future<Map<String, dynamic>> updateCategory(int id, Map<String, dynamic> data) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.put(
          Uri.parse('$baseUrl/api/categories/$id'),
          headers: _headers(token: token),
          body: jsonEncode(data),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'category',
      action: 'update',
      data: data,
      endpoint: '/api/categories/$id',
      method: 'PUT',
    );
  }

  static Future<Map<String, dynamic>> deleteCategory(int id) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.delete(
          Uri.parse('$baseUrl/api/categories/$id'),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'category',
      action: 'delete',
      data: {'id': id},
      endpoint: '/api/categories/$id',
      method: 'DELETE',
    );
  }

  // Products - with offline fallback
  static Future<Map<String, dynamic>> getProducts({String? category, String? search}) async {
    return _withOfflineFallback(
      onlineCall: () async {
        final token = await getToken();
        final params = <String, String>{};
        if (category != null) params['category'] = category;
        if (search != null && search.isNotEmpty) params['search'] = search;
        final response = await http.get(
          _buildUri('/api/products', queryParams: params.isNotEmpty ? params : null),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      offlineCall: () async {
        final cached = await OfflineService.getCachedProducts(category: category, search: search);
        return {'products': cached, 'offline': true};
      },
      cacheOnSuccess: (result) async {
        final products = result['products'];
        if (products is List) {
          await OfflineService.cacheProducts(products);
        }
      },
    );
  }

  static Future<Map<String, dynamic>> getProduct(int id) async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/products/$id'),
      headers: _headers(token: token),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> addProduct({
    required String name,
    String? description,
    required String category,
    int coverImageIndex = 0,
    List<File> images = const [],
  }) async {
    final token = await getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/products'));
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['ngrok-skip-browser-warning'] = 'true';
    request.fields['name'] = name;
    request.fields['description'] = description ?? '';
    request.fields['category'] = category;
    request.fields['coverImageIndex'] = coverImageIndex.toString();
    request.fields['existingImages'] = '[]';

    for (final file in images) {
      final mediaType = _getMediaType(file.path);
      request.files.add(await http.MultipartFile.fromPath(
        'images',
        file.path,
        contentType: mediaType,
      ));
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> updateProduct({
    required int id,
    required String name,
    String? description,
    required String category,
    int coverImageIndex = 0,
    List<String> existingImages = const [],
    List<File> newImages = const [],
  }) async {
    final token = await getToken();
    final request = http.MultipartRequest('PUT', Uri.parse('$baseUrl/api/products/$id'));
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['ngrok-skip-browser-warning'] = 'true';
    request.fields['name'] = name;
    request.fields['description'] = description ?? '';
    request.fields['category'] = category;
    request.fields['coverImageIndex'] = coverImageIndex.toString();
    request.fields['existingImages'] = jsonEncode(existingImages);

    for (final file in newImages) {
      final mediaType = _getMediaType(file.path);
      request.files.add(await http.MultipartFile.fromPath(
        'images',
        file.path,
        contentType: mediaType,
      ));
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> deleteProduct(int id) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.delete(
          Uri.parse('$baseUrl/api/products/$id'),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'product',
      action: 'delete',
      data: {'id': id},
      endpoint: '/api/products/$id',
      method: 'DELETE',
    );
  }

  // Orders - with offline fallback
  static Future<Map<String, dynamic>> getOrders({String? search, String? status, String? priority, int? clientId, bool? upcoming, bool? overdue}) async {
    return _withOfflineFallback(
      onlineCall: () async {
        final token = await getToken();
        final params = <String, String>{};
        if (search != null && search.isNotEmpty) params['search'] = search;
        if (status != null && status.isNotEmpty) params['status'] = status;
        if (priority != null && priority.isNotEmpty) params['priority'] = priority;
        if (clientId != null) params['client_id'] = clientId.toString();
        if (upcoming == true) params['upcoming'] = 'true';
        if (overdue == true) params['overdue'] = 'true';
        final response = await http.get(
          _buildUri('/api/orders', queryParams: params.isNotEmpty ? params : null),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      offlineCall: () async {
        final cached = await OfflineService.getCachedOrders(status: status);
        return {'orders': cached, 'offline': true};
      },
      cacheOnSuccess: (result) async {
        final orders = result['orders'];
        if (orders is List) {
          await OfflineService.cacheOrders(orders);
        }
      },
    );
  }

  static Future<Map<String, dynamic>> getOrder(int id) async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/orders/$id'),
      headers: _headers(token: token),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> addOrder(Map<String, dynamic> data) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.post(
          Uri.parse('$baseUrl/api/orders'),
          headers: _headers(token: token),
          body: jsonEncode(data),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'order',
      action: 'add',
      data: data,
      endpoint: '/api/orders',
      method: 'POST',
    );
  }

  static Future<Map<String, dynamic>> updateOrder(int id, Map<String, dynamic> data) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.put(
          Uri.parse('$baseUrl/api/orders/$id'),
          headers: _headers(token: token),
          body: jsonEncode(data),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'order',
      action: 'update',
      data: data,
      endpoint: '/api/orders/$id',
      method: 'PUT',
    );
  }

  static Future<Map<String, dynamic>> deleteOrder(int id) async {
    return _withOfflineQueue(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.delete(
          Uri.parse('$baseUrl/api/orders/$id'),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      type: 'order',
      action: 'delete',
      data: {'id': id},
      endpoint: '/api/orders/$id',
      method: 'DELETE',
    );
  }

  static Future<Map<String, dynamic>> getOrderStats() async {
    return _withOfflineFallback(
      onlineCall: () async {
        final token = await getToken();
        final response = await http.get(
          Uri.parse('$baseUrl/api/orders/stats/summary'),
          headers: _headers(token: token),
        );
        return jsonDecode(response.body) as Map<String, dynamic>;
      },
      offlineCall: () async {
        final cached = await OfflineService.getCachedOrderStats();
        if (cached != null) return cached;
        return {'stats': {}, 'offline': true};
      },
      cacheOnSuccess: (result) async {
        await OfflineService.cacheOrderStats(result);
      },
    );
  }
}

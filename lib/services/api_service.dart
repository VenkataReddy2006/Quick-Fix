import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/service_model.dart';
import '../models/booking_model.dart';
import '../models/user_model.dart';
import '../models/message_model.dart';
import '../main.dart';

class ApiService {
  static List<ServiceModel>? _servicesCache;
  static final Map<String, double> _serviceRatingsCache = {};
  static final Map<String, int> _serviceReviewsCache = {};
  static bool _hasLoadedFromStorage = false;

  static int? getCachedReviewCount(String serviceId) {
    return _serviceReviewsCache[serviceId];
  }

  static void updateServiceCache(String serviceId, double rating, int count) {
    _serviceRatingsCache[serviceId] = rating;
    _serviceReviewsCache[serviceId] = count;
  }

  static double? getCachedRating(String serviceId) => _serviceRatingsCache[serviceId];
  static int? getCachedReviews(String serviceId) => _serviceReviewsCache[serviceId];

  static String get baseUrl {
    return 'https://quick-fix-backend-zhp3.onrender.com/api';
  }

  static Map<String, String> get _headers {
    final token = localStorageService.getToken();
    if (token != null) {
      return {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      };
    }
    return {
      'Content-Type': 'application/json',
      'Cache-Control': 'no-cache',
      'Pragma': 'no-cache',
    };
  }

  static Future<void> pingStatus() async {
    try {
      final token = localStorageService.getToken();
      if (token == null) return;
      await http.post(
        Uri.parse('$baseUrl/users/status/ping'),
        headers: _headers,
      );
    } catch (_) {}
  }

  static dynamic _processResponse(http.Response response) {
    final body = response.body;
    final statusCode = response.statusCode;

    if (body.isEmpty) {
      if (statusCode >= 200 && statusCode < 300) {
        return null;
      }
      throw Exception('Server returned empty response (Status: $statusCode)');
    }

    final contentType = response.headers['content-type'] ?? '';
    if (!contentType.contains('application/json')) {
      if (statusCode == 413) {
        throw Exception('Image size too large. Please select a smaller photo or reduce quality.');
      }
      if (statusCode >= 400) {
        throw Exception('Server error ($statusCode): The request could not be processed.');
      }
      if (body.contains('<!DOCTYPE html>') || body.contains('<html>')) {
        throw Exception('Received HTML instead of JSON. Check if your backend is configured correctly.');
      }
    }

    try {
      final decoded = json.decode(body);
      if (statusCode >= 200 && statusCode < 300) {
        return decoded;
      } else {
        final message = (decoded is Map && decoded.containsKey('message')) 
            ? decoded['message'] 
            : 'Request failed with status: $statusCode';
        throw Exception(message);
      }
    } catch (e) {
      if (e is FormatException) {
        if (statusCode == 413) {
          throw Exception('Image size too large. Please select a smaller photo.');
        }
        throw Exception('Failed to parse server response ($statusCode).');
      }
      rethrow;
    }
  }

  static Future<List<ServiceModel>> getServices({String? location}) async {
    try {
      final t = DateTime.now().millisecondsSinceEpoch;
      String url = '$baseUrl/services?t=$t';
      if (location != null && location.isNotEmpty) {
        url += '&location=${Uri.encodeComponent(location)}';
      }
      final response = await http.get(Uri.parse(url), headers: _headers);
      final List<dynamic> data = _processResponse(response);
      final services = data.map((json) => ServiceModel.fromJson(json)).toList();
      _servicesCache = services;
      await localStorageService.saveServices(services);
      userUpdateNotifier.value++; // Trigger global UI update
      return services;
    } catch (e) {
      debugPrint('Error loading services: $e');
      return _servicesCache ?? <ServiceModel>[];
    }
  }

  static List<ServiceModel> getCachedServices() {
    if (_servicesCache != null && _servicesCache!.isNotEmpty) return _servicesCache!;
    if (!_hasLoadedFromStorage) {
      _servicesCache = localStorageService.getServices();
      for (var s in _servicesCache ?? <ServiceModel>[]) {
        _serviceRatingsCache[s.id] = s.rating;
        _serviceReviewsCache[s.id] = s.reviews;
      }
      _hasLoadedFromStorage = true;
    }
    return (_servicesCache != null && _servicesCache!.isNotEmpty) 
        ? _servicesCache! 
        : <ServiceModel>[];
  }

  static Future<List<ServiceModel>> getServicesByProvider(String providerId) async {
    try {
      final t = DateTime.now().millisecondsSinceEpoch;
      final response = await http.get(Uri.parse('$baseUrl/services/provider/$providerId?t=$t'), headers: _headers);
      final List<dynamic> data = _processResponse(response);
      return data.map((json) => ServiceModel.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Error loading provider services: $e');
    }
  }

  static Future<List<ServiceModel>> searchServices(String query, {String? location}) async {
    try {
      final t = DateTime.now().millisecondsSinceEpoch;
      final queryParams = {
        'q': query,
        't': t.toString(),
      };
      if (location != null && location.isNotEmpty) {
        queryParams['location'] = location;
      }
      final uri = Uri.parse('$baseUrl/services/search').replace(queryParameters: queryParams);
      final response = await http.get(uri, headers: _headers);
      final List<dynamic> data = _processResponse(response);
      return data.map((json) => ServiceModel.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Search error: $e');
    }
  }

  static Future<ServiceModel> addService(ServiceModel service) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/services'),
        headers: _headers,
        body: json.encode(service.toJson()),
      );
      final data = _processResponse(response);
      return ServiceModel.fromJson(data);
    } catch (e) {
      throw Exception('Error creating service: $e');
    }
  }

  static Future<ServiceModel> updateService(String id, Map<String, dynamic> data) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/services/$id'),
        headers: _headers,
        body: json.encode(data),
      );
      final resData = _processResponse(response);
      return ServiceModel.fromJson(resData);
    } catch (e) {
      throw Exception('Error updating service: $e');
    }
  }

  static Future<void> deleteService(String id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/services/$id'),
        headers: _headers,
      );
      _processResponse(response);
    } catch (e) {
      throw Exception('Error deleting service: $e');
    }
  }

  static Future<List<BookingModel>> getBookings({String? customerId, String? providerId, String? serviceId}) async {
    String url = '$baseUrl/bookings';
    final List<String> params = [];
    if (customerId != null) params.add('customerId=$customerId');
    if (providerId != null) params.add('providerId=$providerId');
    if (serviceId != null) params.add('serviceId=$serviceId');
    
    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }
    
    final response = await http.get(Uri.parse(url), headers: _headers); 
    if (response.statusCode == 200) {
      List data = json.decode(response.body);
      return data.map((json) => BookingModel.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load bookings');
    }
  }

  static Future<BookingModel> addBooking(BookingModel booking) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/bookings'),
        headers: _headers,
        body: json.encode(booking.toJson()..remove('id')),
      );
      final data = _processResponse(response);
      return BookingModel.fromJson(data);
    } catch (e) {
      throw Exception('Error creating booking: $e');
    }
  }

  static Future<BookingModel> updateBookingStatus(String bookingId, String status) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/bookings/$bookingId/status'),
        headers: _headers,
        body: json.encode({'status': status}),
      );
      final data = _processResponse(response);
      return BookingModel.fromJson(data);
    } catch (e) {
      throw Exception('Error updating booking status: $e');
    }
  }

  static Future<Map<String, dynamic>> registerUser(
    String name, String email, String password, String role, String phone,
    {String? profileImagePath, String? location}
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'name': name,
          'email': email,
          'password': password,
          'role': role,
          'phone': phone,
          'profileImagePath': profileImagePath,
          'location': location,
        }),
      );

      final data = _processResponse(response);
      debugPrint('API register successful: ${data['user']}');
      return {
        'token': data['token'],
        'user': UserModel.fromJson(data['user']),
      };
    } catch (e) {
      throw Exception('Registration error: $e');
    }
  }

  static Future<Map<String, dynamic>> loginUser(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );
      
      final data = _processResponse(response);
      var user = UserModel.fromJson(data['user']);
      
      // Ghost Persistence Check
      if (user.location == null || user.location!.isEmpty) {
        final ghostLoc = localStorageService.getPersistentLocation(user.email);
        if (ghostLoc != null) {
          user = user.copyWith(location: ghostLoc);
          debugPrint('--- Restored Ghost Location: $ghostLoc');
        }
      }
      
      debugPrint('--- Login Response User Location: ${user.location}');
      return {
        'token': data['token'],
        'user': user,
      };
    } catch (e) {
      throw Exception('Login error: $e');
    }
  }

  static Future<UserModel> updateUser(UserModel user) async {
    try {
      debugPrint('--- Updating User Location: ${user.location}');
      final response = await http.put(
        Uri.parse('$baseUrl/users/${user.id}'),
        headers: _headers,
        body: json.encode(user.toJson()),
      );
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        // Save to ghost persistence if we have a location
        if (user.location != null && user.location!.isNotEmpty) {
          await localStorageService.savePersistentLocation(user.email, user.location!);
        }
      }
      
      final data = _processResponse(response);
      return UserModel.fromJson(data);
    } catch (e) {
      throw Exception('Update user error: $e');
    }
  }

  static Future<void> deleteAccount(String userId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/users/$userId'),
        headers: _headers,
      ).timeout(const Duration(seconds: 10));
      
      _processResponse(response);
    } catch (e) {
      String message = e.toString();
      if (message.contains('Exception: ')) {
        message = message.replaceAll('Exception: ', '');
      }
      throw Exception(message);
    }
  }

  static Future<bool> checkUserStatus(String userId) async {
    // If we have no ID, we can't check, so assume active to prevent logout loop
    if (userId.isEmpty) {
      debugPrint('Heartbeat: Skipping check for empty userId');
      return true; 
    }

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final response = await http.get(
        Uri.parse('$baseUrl/users/check/$userId?t=$timestamp'), 
        headers: _headers
      ).timeout(const Duration(seconds: 4));
      
      // ONLY return false if the server explicitly tells us the account is gone (404)
      if (response.statusCode == 404) {
        debugPrint('Heartbeat: SERVER CONFIRMED 404 for $userId. Forcing logout.');
        return false;
      }
      
      // For any other status (200, 500, etc.), we don't force logout
      return true;
    } catch (e) {
      // Network errors, timeouts, etc. should NEVER log the user out
      debugPrint('Heartbeat: Suppressed error for $userId: $e');
      return true;
    }
  }

  // Chat Methods
  static Future<void> sendMessage(String receiverId, String? text, {String? imageUrl}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/messages'),
      headers: _headers,
      body: jsonEncode({
        'receiverId': receiverId,
        'text': text,
        'imageUrl': imageUrl,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to send message: ${response.body}');
    }
  }

  static Future<List<MessageModel>> getMessageHistory(String otherId) async {
    final t = DateTime.now().millisecondsSinceEpoch;
    final response = await http.get(
      Uri.parse('$baseUrl/messages/history/$otherId?t=$t'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => MessageModel.fromJson(json)).toList();
    } else {
      throw Exception('Failed to fetch messages: ${response.body}');
    }
  }

  static Future<List<ConversationModel>> getConversations() async {
    final t = DateTime.now().millisecondsSinceEpoch;
    final response = await http.get(
      Uri.parse('$baseUrl/messages/conversations?t=$t'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => ConversationModel.fromJson(json)).toList();
    } else {
      throw Exception('Failed to fetch conversations: ${response.body}');
    }
  }

  static Future<void> submitRating(String bookingId, int rating, String review) async {
    final response = await http.put(
      Uri.parse('$baseUrl/bookings/$bookingId/rate'),
      headers: _headers,
      body: jsonEncode({
        'rating': rating,
        'review': review,
      }),
    );

    _processResponse(response);
  }

  static Future<UserModel> getUserProfile(String userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/profile/$userId'),
      headers: _headers,
    );
    final data = _processResponse(response);
    var user = UserModel.fromJson(data);

    // Ghost Persistence Check
    if (user.location == null || user.location!.isEmpty) {
      final ghostLoc = localStorageService.getPersistentLocation(user.email);
      if (ghostLoc != null) {
        user = user.copyWith(location: ghostLoc);
      }
    }
    return user;
  }

  static Future<void> refreshUserData() async {
    final currentUser = localStorageService.getUser();
    if (currentUser != null) {
      try {
        UserModel updatedUser = await getUserProfile(currentUser.id);
        
        // Force sync pending count and rating from bookings list for providers
        if (updatedUser.role.toLowerCase() == 'servicer') {
          try {
            final bookings = await getBookings(providerId: currentUser.id);
            final pendingCount = bookings.where((b) => b.status == 'Pending' && !b.isExpired).length;
            final acceptedCount = bookings.where((b) => b.status == 'Completed' || b.status == 'Accepted').length;
            
            final ratedBookings = bookings.where((b) => b.isRated).toList();
            double avgRating = 0.0;
            if (ratedBookings.isNotEmpty) {
              avgRating = ratedBookings.map((b) => b.rating).reduce((v, e) => v + e) / ratedBookings.length;
            }
            
            updatedUser = updatedUser.copyWith(
              stats: updatedUser.stats.copyWith(
                requests: pendingCount,
                accepted: acceptedCount,
                rating: avgRating,
              )
            );
          } catch (e) {
            debugPrint('Error syncing provider stats: $e');
          }
        }
        
        // Sync location with ghost persistence if cloud returns null
        var finalUser = updatedUser;
        if (finalUser.location == null || finalUser.location!.isEmpty) {
          final ghostLoc = localStorageService.getPersistentLocation(finalUser.email);
          if (ghostLoc != null) {
            finalUser = finalUser.copyWith(location: ghostLoc);
          }
        }
        
        await localStorageService.saveUser(finalUser);
        userUpdateNotifier.value++; // Trigger UI update
      } catch (e) {
        debugPrint('Refresh user data error: $e');
      }
    }
  }

  static Future<int> getReviewCountFromApi(String providerId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/reviews/count/$providerId'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body)['count'] ?? 0;
    }
    return 0;
  }

  static Future<void> clearChat(String otherId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/messages/history/$otherId'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to clear chat: ${response.body}');
    }
  }
}

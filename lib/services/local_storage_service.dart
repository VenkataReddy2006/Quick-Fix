import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/booking_model.dart';
import '../models/service_model.dart';

class LocalStorageService {
  static const String _userKey = 'current_user';
  static const String _bookingsKey = 'user_bookings_v2';
  static const String _servicesKey = 'user_services_db';
  static const String _onboardingKey = 'has_seen_onboarding';
  static const String _themeKey = 'app_theme_mode';
  static const String _tokenKey = 'jwt_auth_token';

  final SharedPreferences _prefs;

  LocalStorageService(this._prefs);

  static Future<LocalStorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalStorageService(prefs);
  }

  Future<void> setThemeMode(String themeValue) async {
    await _prefs.setString(_themeKey, themeValue);
  }

  String getThemeMode() {
    return _prefs.getString(_themeKey) ?? 'system';
  }

  Future<void> saveUser(UserModel user) async {
    await _prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  UserModel? getUser() {
    final userStr = _prefs.getString(_userKey);
    if (userStr == null) return null;
    return UserModel.fromJson(jsonDecode(userStr));
  }

  Future<void> clearUser() async {
    await _prefs.remove(_userKey);
    await clearToken();
  }

  Future<void> setToken(String token) async {
    await _prefs.setString(_tokenKey, token);
  }

  String? getToken() {
    return _prefs.getString(_tokenKey);
  }

  Future<void> clearToken() async {
    await _prefs.remove(_tokenKey);
  }

  Future<void> setHasSeenOnboarding(bool value) async {
    await _prefs.setBool(_onboardingKey, value);
  }

  bool getHasSeenOnboarding() {
    return _prefs.getBool(_onboardingKey) ?? false;
  }

  Future<void> addBooking(BookingModel booking) async {
    final bookings = getBookings();
    bookings.add(booking);
    await _prefs.setStringList(
      _bookingsKey,
      bookings.map((b) => jsonEncode(b.toJson())).toList(),
    );
  }

  List<BookingModel> getBookings() {
    final listStr = _prefs.getStringList(_bookingsKey) ?? [];
    return listStr
        .map((str) => BookingModel.fromJson(jsonDecode(str)))
        .toList();
  }

  Future<void> updateBookingStatus(String bookingId, String newStatus) async {
    final bookings = getBookings();
    final updatedBookings = bookings.map((b) {
      if (b.id == bookingId) {
        return b.copyWith(status: newStatus);
      }
      return b;
    }).toList();

    await _prefs.setStringList(
      _bookingsKey,
      updatedBookings.map((b) => jsonEncode(b.toJson())).toList(),
    );
  }

  Future<void> addService(ServiceModel service) async {
    final services = getServices();
    services.insert(0, service);
    await _prefs.setStringList(
      _servicesKey,
      services.map((s) => jsonEncode(s.toJson())).toList(),
    );
  }

  Future<void> saveServices(List<ServiceModel> services) async {
    await _prefs.setStringList(
      _servicesKey,
      services.map((s) => jsonEncode(s.toJson())).toList(),
    );
  }

  List<ServiceModel> getServices() {
    final listStr = _prefs.getStringList(_servicesKey) ?? [];
    try {
      return listStr
          .map((str) => ServiceModel.fromJson(jsonDecode(str)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> savePersistentLocation(String email, String location) async {
    await _prefs.setString('ghost_loc_${email.toLowerCase()}', location);
  }

  String? getPersistentLocation(String email) {
    return _prefs.getString('ghost_loc_${email.toLowerCase()}');
  }
}

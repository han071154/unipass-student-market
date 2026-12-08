import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/api_client.dart';

class AuthProvider extends ChangeNotifier {
  final Dio _dio = ApiClient().dio;

  UserModel? _user;
  String? _token;
  bool _isLoading = false;
  String? _error;

  UserModel? get user => _user;
  String? get token => _token;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _token != null && _user != null;

  Future<void> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString('auth_token');
    if (savedToken == null || savedToken.isEmpty) return;

    _token = savedToken;
    try {
      final res = await _dio.get('/auth/me');
      _user = UserModel.fromJson(res.data['data'] as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {
      await logout();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _dio.post('/auth/login', data: {
        'email': email.trim(),
        'password': password,
      });
      final data = res.data['data'] as Map<String, dynamic>;
      _token = data['token']?.toString();
      _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      final prefs = await SharedPreferences.getInstance();
      if (_token != null) {
        await prefs.setString('auth_token', _token!);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _error = (e.response?.data is Map)
          ? e.response?.data['message']?.toString()
          : 'Không thể kết nối đến máy chủ.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    String? studentId,
    String? university,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _dio.post('/auth/register', data: {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'password': password,
        if (studentId != null && studentId.isNotEmpty) 'student_id': studentId.trim(),
        if (university != null && university.isNotEmpty) 'university': university.trim(),
      });
      final data = res.data['data'] as Map<String, dynamic>;
      _token = data['token']?.toString();
      _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      final prefs = await SharedPreferences.getInstance();
      if (_token != null) {
        await prefs.setString('auth_token', _token!);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _error = (e.response?.data is Map)
          ? e.response?.data['message']?.toString()
          : 'Đăng ký thất bại.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _user = null;
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    notifyListeners();
  }
}

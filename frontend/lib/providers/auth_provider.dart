import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/api_client.dart';

class AuthProvider extends ChangeNotifier {
  final Dio _dio = ApiClient().dio;

  UserModel? _user;
  String? _token;
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  String? _error;

  UserModel? get user => _user;
  String? get token => _token;
  bool get isLoading => _isLoading;
  bool get isGoogleLoading => _isGoogleLoading;
  bool get isAnyLoading => _isLoading || _isGoogleLoading;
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

  Future<bool> loginWithGoogle() async {
    _isGoogleLoading = true;
    _error = null;
    notifyListeners();

    try {
      const webClientId = String.fromEnvironment(
        'GOOGLE_WEB_CLIENT_ID',
        defaultValue:
            '945642887266-8dpg79qf6dkq1gh7nnq28bqj6tphe68v.apps.googleusercontent.com',
      );
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: webClientId.isNotEmpty ? webClientId : null,
      );

      final account = await googleSignIn.signIn();
      if (account == null) {
        _isGoogleLoading = false;
        notifyListeners();
        return false; // Người dùng hủy chọn tài khoản
      }

      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        _error =
            'Không lấy được Google ID Token. Hãy kiểm tra cấu hình Web Client ID / SHA-1.';
        _isGoogleLoading = false;
        notifyListeners();
        return false;
      }

      final res = await _dio.post('/auth/google', data: {
        'id_token': idToken,
      });
      final data = res.data['data'] as Map<String, dynamic>;
      _token = data['token']?.toString();
      _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      final prefs = await SharedPreferences.getInstance();
      if (_token != null) {
        await prefs.setString('auth_token', _token!);
      }
      _isGoogleLoading = false;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _error = (e.response?.data is Map)
          ? e.response?.data['message']?.toString()
          : 'Đăng nhập Google thất bại.';
      _isGoogleLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Lỗi Google Sign-In: $e';
      _isGoogleLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateBankInfo({
    required String bankName,
    required String bankAccountNumber,
    required String bankAccountName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _dio.put('/auth/bank-info', data: {
        'bank_name': bankName.trim(),
        'bank_account_number': bankAccountNumber.trim(),
        'bank_account_name': bankAccountName.trim(),
      });
      _user = UserModel.fromJson(res.data['data'] as Map<String, dynamic>);
      _isLoading = false;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _error = (e.response?.data is Map)
          ? e.response?.data['message']?.toString()
          : 'Không thể cập nhật thông tin ngân hàng.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _user = null;
    _token = null;
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    notifyListeners();
  }
}

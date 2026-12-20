import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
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

  Future<void> refreshMe() async {
    if (_token == null) return;
    try {
      final res = await _dio.get('/auth/me');
      _user = UserModel.fromJson(res.data['data'] as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {}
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
    String accountType = 'student',
    String? studentId,
    String? university,
    String? area,
    String? phone,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _dio.post('/auth/register', data: {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'password': password,
        'account_type': accountType,
        if (studentId != null && studentId.isNotEmpty) 'student_id': studentId.trim(),
        if (university != null && university.isNotEmpty) 'university': university.trim(),
        if (area != null && area.isNotEmpty) 'area': area.trim(),
        if (phone != null && phone.isNotEmpty) 'phone': phone.trim(),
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
            '945642887266-r8svuer0s20m4isd4jjgu6m44jfnt55d.apps.googleusercontent.com',
      );
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        clientId: kIsWeb && webClientId.isNotEmpty ? webClientId : null,
        serverClientId:
            !kIsWeb && webClientId.isNotEmpty ? webClientId : null,
      );

      final account = await googleSignIn.signIn();
      if (account == null) {
        _isGoogleLoading = false;
        notifyListeners();
        return false;
      }

      final auth = await account.authentication;
      final idToken = auth.idToken;
      final accessToken = auth.accessToken;
      if ((idToken == null || idToken.isEmpty) &&
          (accessToken == null || accessToken.isEmpty)) {
        _error =
            'Không lấy được Google Token. Hãy kiểm tra cấu hình Web Client ID / SHA-1.';
        _isGoogleLoading = false;
        notifyListeners();
        return false;
      }

      final res = await _dio.post('/auth/google', data: {
        if (idToken != null && idToken.isNotEmpty) 'id_token': idToken,
        if (accessToken != null && accessToken.isNotEmpty)
          'access_token': accessToken,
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

  Future<bool> updateProfile({
    String? fullName,
    String? accountType,
    String? university,
    String? area,
    String? phone,
    String? studentId,
    XFile? avatar,
  }) async {
    _error = null;
    try {
      final formData = FormData.fromMap({
        if (fullName != null) 'full_name': fullName.trim(),
        if (accountType != null) 'account_type': accountType,
        if (university != null) 'university': university.trim(),
        if (area != null) 'area': area.trim(),
        if (phone != null) 'phone': phone.trim(),
        if (studentId != null) 'student_id': studentId.trim(),
      });

      if (avatar != null) {
        final bytes = await avatar.readAsBytes();
        formData.files.add(MapEntry(
          'avatar',
          MultipartFile.fromBytes(bytes, filename: avatar.name),
        ));
      }

      final res = await _dio.put('/auth/profile', data: formData);
      _user = UserModel.fromJson(res.data['data'] as Map<String, dynamic>);
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _error = (e.response?.data is Map)
          ? e.response?.data['message']?.toString()
          : 'Cập nhật hồ sơ thất bại.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateBankInfo({
    required String bankName,
    required String accountNumber,
    required String accountName,
  }) async {
    _error = null;
    try {
      final res = await _dio.put('/auth/bank-info', data: {
        'bank_name': bankName.trim(),
        'bank_account_number': accountNumber.trim(),
        'bank_account_name': accountName.trim(),
      });
      _user = UserModel.fromJson(res.data['data'] as Map<String, dynamic>);
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _error = (e.response?.data is Map)
          ? e.response?.data['message']?.toString()
          : 'Không thể lưu thông tin ngân hàng.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitVerification({
    required String accountType,
    required String institutionOrArea,
    required XFile document,
  }) async {
    _error = null;
    try {
      final bytes = await document.readAsBytes();
      final formData = FormData.fromMap({
        'account_type': accountType,
        'institution_or_area': institutionOrArea.trim(),
        'document': MultipartFile.fromBytes(bytes, filename: document.name),
      });
      await _dio.post('/auth/verify', data: formData);
      await refreshMe();
      return true;
    } on DioException catch (e) {
      _error = (e.response?.data is Map)
          ? e.response?.data['message']?.toString()
          : 'Không thể gửi hồ sơ xác thực.';
      notifyListeners();
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchNotifications() async {
    try {
      final res = await _dio.get('/auth/notifications');
      final list = (res.data['data'] as List?) ?? [];
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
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

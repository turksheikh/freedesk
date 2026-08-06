import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import 'api_service.dart';

class AuthService extends ChangeNotifier {
  final ApiService api;

  String? _token;
  String? _email;
  String? _type;
  String? _orgId;
  bool _loading = false;

  AuthService(this.api);

  bool get isLoggedIn => _token != null;
  String? get token => _token;
  String? get email => _email;
  bool get isDashboardUser => _type == 'dashboard';
  String? get orgId => _orgId;
  bool get loading => _loading;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    if (_token != null) {
      api.setToken(_token!);
      await fetchMe();
    }
  }

  Future<void> login(String email, String password) async {
    _loading = true;
    notifyListeners();
    try {
      final res = await api.post('/auth/login', {
        'email': email,
        'password': password,
      });
      applyLoginResponse(res);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setFromResponse(Map<String, dynamic> res) {
    _loading = true;
    notifyListeners();
    applyLoginResponse(res);
    _loading = false;
    notifyListeners();
  }

  void applyLoginResponse(Map<String, dynamic> res) {
    _token = res['access_token'];
    _type = res['type'];
    _email = res['email'];
    api.setToken(_token!);
    _saveTokenSync();
  }

  void _saveTokenSync() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', _token!);
  }

  Future<void> fetchMe() async {
    try {
      final res = await api.get('/users/me');
      _email = res['email'];
      _type = res['type'] ?? _type;
      _orgId = res['orgId'];
      notifyListeners();
    } catch (_) {
      logout();
    }
  }

  void logout() {
    _token = null;
    _email = null;
    _type = null;
    SharedPreferences.getInstance().then((p) => p.remove('token'));
    notifyListeners();
  }
}
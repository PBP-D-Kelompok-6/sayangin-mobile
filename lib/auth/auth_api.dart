// Pemanggilan API Autentikasi (/api/auth/... di sayangin/main/api.py).
// Memakai CookieRequest (pbp_django_auth) sehingga sesi login otomatis terbagi ke semua modul.
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../shared/api_config.dart';
import 'models.dart';

class AuthApiException implements Exception {
  final String message;
  final Map<String, dynamic> fieldErrors;

  const AuthApiException(this.message, [this.fieldErrors = const {}]);

  // Ambil pesan error pertama untuk satu field, mis. {"email": ["Email sudah terpakai."]}
  String? fieldError(String field) {
    final value = fieldErrors[field];
    if (value is List && value.isNotEmpty) return value.first.toString();
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  @override
  String toString() => message;
}

class AuthApi {
  final CookieRequest request;

  AuthApi(this.request);

  Future<AuthResult> login({
    required String identity,
    required String password,
  }) async {
    final dynamic json;
    try {
      json = await request.login('$baseUrl/api/auth/login/', {
        'identity': identity.trim(),
        'password': password,
      });
    } on FormatException {
      throw const AuthApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['user'] is Map) {
      return AuthResult.fromJson(json);
    }

    throw _parseError(json, fallback: 'Email/username atau kata sandi salah.');
  }

  Future<AuthResult> register({
    required String email,
    required String password,
    required String confirm,
    String username = '',
    String role = 'PERSONAL',
  }) async {
    final payload = <String, String>{
      'email': email.trim(),
      'password': password,
      'confirm': confirm,
      'role': role.toUpperCase(),
    };
    if (username.trim().isNotEmpty) {
      payload['username'] = username.trim();
    }

    final dynamic json;
    try {
      json = await request.post('$baseUrl/api/auth/register/', payload);
    } on FormatException {
      throw const AuthApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['user'] is Map) {
      // CookieRequest.post() menyimpan cookie sesi, tetapi tidak mengeset loggedIn = true.
      request.loggedIn = true;
      request.jsonData = json;
      return AuthResult.fromJson(json);
    }

    throw _parseError(
      json,
      fallback: 'Pendaftaran gagal. Periksa kembali isianmu.',
    );
  }

  // Mengecek sesi yang tersimpan dan mengambil data user aktif dari /api/auth/me/.
  Future<AuthResult?> me() async {
    await request.init();
    if (!request.loggedIn) return null;

    final dynamic json;
    try {
      json = await request.get('$baseUrl/api/auth/me/');
    } on FormatException {
      return null;
    }

    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['user'] is Map) {
      request.loggedIn = true;
      return AuthResult.fromJson(json);
    }

    // Sesi di server sudah kedaluwarsa (403); bersihkan cookie lokal.
    await clearLocalSession();
    return null;
  }

  Future<void> logout() async {
    try {
      await request.logout('$baseUrl/api/auth/logout/');
    } catch (_) {
      // Tetap bersihkan sesi lokal walau jaringan gagal agar user tidak terjebak login.
    } finally {
      await clearLocalSession();
    }
  }

  Future<void> clearLocalSession() async {
    request.loggedIn = false;
    request.jsonData = {};
    request.cookies = {};
    request.headers.remove('cookie');
    try {
      await request.init();
      request.loggedIn = false;
      request.jsonData = {};
      request.cookies = {};
      request.headers.remove('cookie');
      await request.persist('{}');
    } catch (_) {
      // Tetap kosongkan state di memori bila penyimpanan lokal belum tersedia.
    }
  }

  AuthApiException _parseError(dynamic json, {required String fallback}) {
    if (json is Map<String, dynamic>) {
      final rawErrors = json['errors'];
      final fieldErrors = rawErrors is Map<String, dynamic>
          ? rawErrors
          : (rawErrors is Map
                ? Map<String, dynamic>.from(rawErrors)
                : const <String, dynamic>{});
      final message = (json['message'] ?? json['detail'] ?? fallback)
          .toString();
      return AuthApiException(
        message.isEmpty ? fallback : message,
        fieldErrors,
      );
    }
    return AuthApiException(fallback);
  }
}

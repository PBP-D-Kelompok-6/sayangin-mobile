// State autentikasi & otorisasi global (tamu / personal / lembaga) untuk seluruh aplikasi.
import 'package:flutter/foundation.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../lemari/lemari_api.dart';
import 'auth_api.dart';
import 'models.dart';

class AuthProvider extends ChangeNotifier {
  final CookieRequest request;
  late final AuthApi _api = AuthApi(request);

  AuthUser? _user;
  String? _lastNextStep;
  bool _initialized = false;
  bool _loading = false;
  int _authVersion = 0;

  AuthProvider(this.request);

  AuthUser? get user => _user;

  bool get isLoggedIn => _user != null && request.loggedIn;

  bool get isPersonal => isLoggedIn && (user?.isPersonal == true);

  bool get isLembaga => isLoggedIn && (user?.isLembaga == true);

  bool get isGuest => !isLoggedIn;

  bool get initialized => _initialized;

  bool get loading => _loading;

  String? get lastNextStep => _lastNextStep;

  // Naik setiap kali status sesi berubah; berguna untuk memicu muat ulang tab/halaman.
  int get authVersion => _authVersion;

  Future<void> initialize() async {
    if (_initialized) return;
    _loading = true;
    notifyListeners();
    try {
      final result = await _api.me();
      _user = result?.user;
      _lastNextStep = result?.nextStep;
      if (_user != null) _authVersion++;
    } catch (_) {
      // Biarkan aplikasi tetap bisa dibuka sebagai tamu bila offline.
      _user = null;
    } finally {
      _initialized = true;
      _loading = false;
      notifyListeners();
    }
  }

  Future<AuthResult> login({
    required String identity,
    required String password,
  }) async {
    _loading = true;
    notifyListeners();
    try {
      final result = await _api.login(identity: identity, password: password);
      LemariApi.clearPhotoCache();
      _user = result.user;
      _lastNextStep = result.nextStep;
      _authVersion++;
      return result;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<AuthResult> register({
    required String email,
    required String password,
    required String confirm,
    String username = '',
    String role = 'PERSONAL',
  }) async {
    _loading = true;
    notifyListeners();
    try {
      final result = await _api.register(
        email: email,
        password: password,
        confirm: confirm,
        username: username,
        role: role,
      );
      LemariApi.clearPhotoCache();
      _user = result.user;
      _lastNextStep = result.nextStep;
      _authVersion++;
      return result;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // Sinkronkan ringkasan user di memori setelah edit profil / ubah kata sandi berhasil.
  void updateUserSummary({
    String? fullName,
    String? firstName,
    String? email,
    String? phoneNumber,
    bool? hasUsablePassword,
    bool? onboardingComplete,
  }) {
    if (_user == null) return;
    _user = _user!.copyWith(
      fullName: fullName,
      firstName: firstName,
      email: email,
      phoneNumber: phoneNumber,
      hasUsablePassword: hasUsablePassword,
      onboardingComplete: onboardingComplete,
    );
    notifyListeners();
  }

  // Bersihkan state & cookie lokal setelah server mengakhiri sesi (mis. hapus akun).
  Future<void> clearSessionLocally() async {
    try {
      await _api.clearLocalSession();
    } catch (_) {
      // Abaikan bila SharedPreferences belum tersedia (mis. di unit test).
    }
    LemariApi.clearPhotoCache();
    _user = null;
    _lastNextStep = null;
    _authVersion++;
    notifyListeners();
  }

  Future<void> logout() async {
    _loading = true;
    notifyListeners();
    try {
      await _api.logout();
    } finally {
      LemariApi.clearPhotoCache();
      _user = null;
      _lastNextStep = null;
      _authVersion++;
      _loading = false;
      notifyListeners();
    }
  }
}

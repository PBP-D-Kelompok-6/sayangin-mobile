// Pemanggilan API Profil:
// - GET /api/profile/ & GET /api/lembaga/profile/
// - POST /api/profile/update/ (ubah data diri akun personal)
// - POST /api/profile/preferences/ (ubah preferensi akun personal)
import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../auth/models.dart';
import '../shared/api_config.dart';
import 'models.dart';

class ProfileApiException implements Exception {
  final String message;
  final Map<String, dynamic> fieldErrors;

  const ProfileApiException(this.message, [this.fieldErrors = const {}]);

  String? fieldError(String field) {
    final value = fieldErrors[field];
    if (value is List && value.isNotEmpty) return value.first.toString();
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  @override
  String toString() => message;
}

class ProfileApi {
  final CookieRequest request;

  ProfileApi(this.request);

  Future<ProfileOverview> fetchProfile(AuthUser user) async {
    if (user.isLembaga) {
      return ProfileOverview.lembaga(await fetchLembagaProfile());
    }
    return ProfileOverview.personal(await fetchPersonalProfile());
  }

  Future<PersonalProfileData> fetchPersonalProfile() async {
    final dynamic json;
    try {
      json = await request.get('$baseUrl/api/profile/');
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json);
    if (json is Map<String, dynamic> && json['user'] is Map) {
      return PersonalProfileData.fromJson(json);
    }
    throw const ProfileApiException('Gagal membaca data profil.');
  }

  Future<LembagaProfileData> fetchLembagaProfile() async {
    final dynamic json;
    try {
      json = await request.get('$baseUrl/api/lembaga/profile/');
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json);
    if (json is Map<String, dynamic> && json['user'] is Map) {
      return LembagaProfileData.fromJson(json);
    }
    throw const ProfileApiException('Gagal membaca data profil lembaga.');
  }

  Future<UpdatedPersonalUser> updateProfile({
    required String fullName,
    required String email,
    required String phoneNumber,
  }) async {
    final dynamic json;
    try {
      json = await request.postJson(
        '$baseUrl/api/profile/update/',
        jsonEncode({
          'full_name': fullName.trim(),
          'email': email.trim(),
          'phone_number': phoneNumber.trim(),
        }),
      );
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal menyimpan perubahan data diri.');
    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['user'] is Map) {
      return UpdatedPersonalUser.fromJson(
        Map<String, dynamic>.from(json['user'] as Map),
      );
    }
    throw const ProfileApiException('Gagal menyimpan perubahan data diri.');
  }

  Future<UserPreferences> updatePreferences({
    required List<String> sizes,
    required List<String> categories,
    required bool reminderEnabled,
    required bool emailNewsEnabled,
  }) async {
    final dynamic json;
    try {
      json = await request.postJson(
        '$baseUrl/api/profile/preferences/',
        jsonEncode({
          'sizes': sizes,
          'categories': categories,
          'reminder': reminderEnabled,
          'email_newsletter': emailNewsEnabled,
        }),
      );
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal menyimpan preferensi.');
    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['preferences'] is Map) {
      return UserPreferences.fromJson(
        Map<String, dynamic>.from(json['preferences'] as Map),
      );
    }
    throw const ProfileApiException('Gagal menyimpan preferensi.');
  }

  Future<InstitutionData> saveLembagaProfile({
    required String name,
    required String institutionType,
    required String address,
    String city = '',
    String personInCharge = '',
    String contactPhone = '',
    String email = '',
    String description = '',
    int? beneficiariesCount,
    int? foundedYear,
    String legalDocumentName = '',
  }) async {
    final payload = <String, dynamic>{
      'name': name.trim(),
      'institution_type': institutionType.trim().toUpperCase(),
      'address': address.trim(),
      'city': city.trim(),
      'person_in_charge': personInCharge.trim(),
      'contact_phone': contactPhone.trim(),
      'email': email.trim(),
      'description': description.trim(),
      'beneficiaries_count': beneficiariesCount,
      'founded_year': foundedYear,
      'legal_document_name': legalDocumentName.trim(),
    };

    final dynamic json;
    try {
      json = await request.postJson(
        '$baseUrl/api/lembaga/profile/',
        jsonEncode(payload),
      );
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal menyimpan profil lembaga.');
    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['institution'] is Map) {
      return InstitutionData.fromJson(
        Map<String, dynamic>.from(json['institution'] as Map),
      );
    }
    throw const ProfileApiException('Gagal menyimpan profil lembaga.');
  }

  Future<List<UserAddress>> fetchAddresses({
    String label = '',
    String query = '',
  }) async {
    final params = <String, String>{};
    if (label.trim().isNotEmpty && label.trim().toUpperCase() != 'ALL') {
      params['label'] = label.trim().toUpperCase();
    }
    if (query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    final uri = Uri.parse('$baseUrl/api/addresses/')
        .replace(queryParameters: params.isEmpty ? null : params);

    final dynamic json;
    try {
      json = await request.get(uri.toString());
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal memuat daftar alamat.');
    if (json is List) {
      return [
        for (final row in json)
          if (row is Map) UserAddress.fromJson(Map<String, dynamic>.from(row)),
      ];
    }
    throw const ProfileApiException('Gagal membaca daftar alamat.');
  }

  Future<UserAddress> addAddress({
    required String label,
    required String recipientName,
    required String phoneNumber,
    required String address,
    required String city,
    String province = '',
    String district = '',
    String subdistrict = '',
    String rajaongkirDestinationId = '',
    String postalCode = '',
    bool isPrimary = false,
  }) async {
    final dynamic json;
    try {
      json = await request.postJson(
        '$baseUrl/api/addresses/add/',
        jsonEncode({
          'label': label.trim().toUpperCase(),
          'recipient_name': recipientName.trim(),
          'phone_number': phoneNumber.trim(),
          'address': address.trim(),
          'city': city.trim(),
          'province': province.trim(),
          'district': district.trim(),
          'subdistrict': subdistrict.trim(),
          'rajaongkir_destination_id': rajaongkirDestinationId.trim(),
          'postal_code': postalCode.trim(),
          'is_primary': isPrimary,
        }),
      );
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal menambahkan alamat.');
    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['address'] is Map) {
      return UserAddress.fromJson(
        Map<String, dynamic>.from(json['address'] as Map),
      );
    }
    throw const ProfileApiException('Gagal menambahkan alamat.');
  }

  Future<UserAddress> editAddress(
    int addressId, {
    required String label,
    required String recipientName,
    required String phoneNumber,
    required String address,
    required String city,
    String province = '',
    String district = '',
    String subdistrict = '',
    String rajaongkirDestinationId = '',
    String postalCode = '',
    bool isPrimary = false,
  }) async {
    final dynamic json;
    try {
      json = await request.postJson(
        '$baseUrl/api/addresses/$addressId/edit/',
        jsonEncode({
          'label': label.trim().toUpperCase(),
          'recipient_name': recipientName.trim(),
          'phone_number': phoneNumber.trim(),
          'address': address.trim(),
          'city': city.trim(),
          'province': province.trim(),
          'district': district.trim(),
          'subdistrict': subdistrict.trim(),
          'rajaongkir_destination_id': rajaongkirDestinationId.trim(),
          'postal_code': postalCode.trim(),
          'is_primary': isPrimary,
        }),
      );
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal memperbarui alamat.');
    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['address'] is Map) {
      return UserAddress.fromJson(
        Map<String, dynamic>.from(json['address'] as Map),
      );
    }
    throw const ProfileApiException('Gagal memperbarui alamat.');
  }

  Future<void> deleteAddress(int addressId) async {
    final dynamic json;
    try {
      json = await request.postJson(
        '$baseUrl/api/addresses/$addressId/delete/',
        jsonEncode(const <String, dynamic>{}),
      );
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal menghapus alamat.');
  }

  Future<UserAddress> setPrimaryAddress(int addressId) async {
    final dynamic json;
    try {
      json = await request.postJson(
        '$baseUrl/api/addresses/$addressId/set-primary/',
        jsonEncode(const <String, dynamic>{}),
      );
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal mengubah alamat utama.');
    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['address'] is Map) {
      return UserAddress.fromJson(
        Map<String, dynamic>.from(json['address'] as Map),
      );
    }
    throw const ProfileApiException('Gagal mengubah alamat utama.');
  }

  Future<DestinationSearchResult> searchDestinations(
    String query, {
    int limit = 12,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      return const DestinationSearchResult(source: 'local', results: []);
    }
    final uri = Uri.parse('$baseUrl/api/rajaongkir/destinations/')
        .replace(queryParameters: {'q': trimmed, 'limit': '$limit'});

    final dynamic json;
    try {
      json = await request.get(uri.toString());
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal mencari wilayah RajaOngkir.');
    if (json is Map<String, dynamic>) {
      return DestinationSearchResult.fromJson(json);
    }
    throw const ProfileApiException('Gagal membaca hasil pencarian wilayah.');
  }

  Future<String> changePassword({
    String oldPassword = '',
    required String newPassword1,
    required String newPassword2,
  }) async {
    final dynamic json;
    try {
      json = await request.postJson(
        '$baseUrl/api/security/password/',
        jsonEncode({
          'old_password': oldPassword,
          'new_password1': newPassword1,
          'new_password2': newPassword2,
        }),
      );
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal memperbarui kata sandi.');
    if (json is Map<String, dynamic> && json['status'] == 'ok') {
      return (json['message'] ?? 'Kata sandi berhasil diperbarui.').toString();
    }
    throw const ProfileApiException('Gagal memperbarui kata sandi.');
  }

  Future<String> deleteAccount({
    String password = '',
    String confirmText = '',
  }) async {
    final dynamic json;
    try {
      json = await request.postJson(
        '$baseUrl/api/security/delete-account/',
        jsonEncode({'password': password, 'confirm_text': confirmText}),
      );
    } on FormatException {
      throw const ProfileApiException(
        'Server mengembalikan respons yang tidak valid.',
      );
    }

    _throwIfError(json, fallback: 'Gagal menghapus akun.');
    if (json is Map<String, dynamic> && json['status'] == 'ok') {
      return (json['message'] ?? 'Akun Anda telah dihapus.').toString();
    }
    throw const ProfileApiException('Gagal menghapus akun.');
  }

  void _throwIfError(
    dynamic json, {
    String fallback = 'Terjadi kesalahan saat memuat profil.',
  }) {
    if (json is Map) {
      if (json.containsKey('detail')) {
        final detail = json['detail'].toString();
        throw ProfileApiException(
          detail.startsWith('Authentication credentials')
              ? 'Masuk dulu untuk melihat halaman ini.'
              : detail,
        );
      }
      if (json['status'] == 'error') {
        final rawErrors = json['errors'];
        final fieldErrors = rawErrors is Map<String, dynamic>
            ? rawErrors
            : (rawErrors is Map
                  ? Map<String, dynamic>.from(rawErrors)
                  : const <String, dynamic>{});
        final message = (json['message'] ?? fallback).toString();
        throw ProfileApiException(
          message.isEmpty ? fallback : message,
          fieldErrors,
        );
      }
    }
  }
}

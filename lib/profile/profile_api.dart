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
      throw const ProfileApiException('Server mengembalikan respons yang tidak valid.');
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
      throw const ProfileApiException('Server mengembalikan respons yang tidak valid.');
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
      throw const ProfileApiException('Server mengembalikan respons yang tidak valid.');
    }

    _throwIfError(json, fallback: 'Gagal menyimpan perubahan data diri.');
    if (json is Map<String, dynamic> &&
        json['status'] == 'ok' &&
        json['user'] is Map) {
      return UpdatedPersonalUser.fromJson(Map<String, dynamic>.from(json['user'] as Map));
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
      throw const ProfileApiException('Server mengembalikan respons yang tidak valid.');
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
      throw const ProfileApiException('Server mengembalikan respons yang tidak valid.');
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

  void _throwIfError(dynamic json, {String fallback = 'Terjadi kesalahan saat memuat profil.'}) {
    if (json is Map) {
      if (json.containsKey('detail')) {
        throw ProfileApiException(json['detail'].toString());
      }
      if (json['status'] == 'error') {
        final rawErrors = json['errors'];
        final fieldErrors = rawErrors is Map<String, dynamic>
            ? rawErrors
            : (rawErrors is Map
                ? Map<String, dynamic>.from(rawErrors)
                : const <String, dynamic>{});
        final message = (json['message'] ?? fallback).toString();
        throw ProfileApiException(message.isEmpty ? fallback : message, fieldErrors);
      }
    }
  }
}

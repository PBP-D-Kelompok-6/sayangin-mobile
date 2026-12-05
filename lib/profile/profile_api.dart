// Pemanggilan API Profil (/api/profile/ & /api/lembaga/profile/ di sayangin/main/api.py).
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../auth/models.dart';
import '../shared/api_config.dart';
import 'models.dart';

class ProfileApiException implements Exception {
  final String message;

  const ProfileApiException(this.message);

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

  void _throwIfError(dynamic json) {
    if (json is Map) {
      if (json.containsKey('detail')) {
        throw ProfileApiException(json['detail'].toString());
      }
      if (json['status'] == 'error') {
        throw ProfileApiException(
          (json['message'] ?? 'Terjadi kesalahan saat memuat profil.')
              .toString(),
        );
      }
    }
  }
}

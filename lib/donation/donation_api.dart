import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../shared/api_config.dart';
import 'models.dart';

export '../shared/api_config.dart' show baseUrl;

class DonationApiException implements Exception {
  final String message;
  final Map<String, dynamic> fieldErrors;

  DonationApiException(this.message, [this.fieldErrors = const {}]);

  @override
  String toString() => message;
}

class DonationApi {
  final CookieRequest request;

  DonationApi(this.request);

  // =========================================================================
  // 1. KEBUTUHAN DONASI
  // =========================================================================

  /// `GET /donasi/api/v1/kebutuhan/?q=&kategori=`
  Future<List<Kebutuhan>> fetchKebutuhanAktif({String q = '', String kategori = ''}) async {
    final query = Uri(queryParameters: {
      if (q.trim().isNotEmpty) 'q': q.trim(),
      if (kategori.trim().isNotEmpty) 'kategori': kategori.trim(),
    }).query;
    final url = '$baseUrl/donasi/api/v1/kebutuhan/${query.isEmpty ? '' : '?$query'}';
    final json = await _send('GET', url);
    return [for (final row in (json as List)) Kebutuhan.fromJson(row)];
  }

  /// `GET /donasi/api/v1/kebutuhan/<id>/`
  Future<Kebutuhan> fetchKebutuhanDetail(int id) async {
    final json = await _send('GET', '$baseUrl/donasi/api/v1/kebutuhan/$id/');
    return Kebutuhan.fromJson(json);
  }

  /// `GET /donasi/api/v1/kebutuhan/saya/` (Khusus Lembaga Mitra)
  Future<List<Kebutuhan>> fetchKebutuhanSaya() async {
    final json = await _send('GET', '$baseUrl/donasi/api/v1/kebutuhan/saya/');
    return [for (final row in (json as List)) Kebutuhan.fromJson(row)];
  }

  /// `POST /donasi/api/v1/kebutuhan/` (Khusus Lembaga Mitra)
  Future<Kebutuhan> createKebutuhan(Map<String, dynamic> data) async {
    final json = await _send('POST', '$baseUrl/donasi/api/v1/kebutuhan/', data);
    return Kebutuhan.fromJson(json);
  }

  /// `PATCH /donasi/api/v1/kebutuhan/<id>/` (Khusus Lembaga pemilik)
  Future<Kebutuhan> updateKebutuhan(int id, Map<String, dynamic> data) async {
    final json = await _send('PATCH', '$baseUrl/donasi/api/v1/kebutuhan/$id/', data);
    return Kebutuhan.fromJson(json);
  }

  /// `DELETE /donasi/api/v1/kebutuhan/<id>/` (Khusus Lembaga pemilik)
  Future<void> deleteKebutuhan(int id) async {
    await _send('DELETE', '$baseUrl/donasi/api/v1/kebutuhan/$id/');
  }

  // =========================================================================
  // 2. PENAWARAN DONASI (Donatur & Lembaga)
  // =========================================================================

  /// `GET /donasi/api/v1/penawaran/`
  /// Donatur -> daftar donasi miliknya; Lembaga -> tawaran masuk.
  Future<List<Penawaran>> fetchPenawaran() async {
    final json = await _send('GET', '$baseUrl/donasi/api/v1/penawaran/');
    return [for (final row in (json as List)) Penawaran.fromJson(row)];
  }

  /// `GET /donasi/api/v1/penawaran/<id>/`
  Future<Penawaran> fetchPenawaranDetail(int id) async {
    final json = await _send('GET', '$baseUrl/donasi/api/v1/penawaran/$id/');
    return Penawaran.fromJson(json);
  }

  /// `POST /donasi/api/v1/penawaran/` (Khusus Donatur)
  Future<Penawaran> createPenawaran(Map<String, dynamic> data) async {
    final json = await _send('POST', '$baseUrl/donasi/api/v1/penawaran/', data);
    return Penawaran.fromJson(json);
  }

  /// `POST /donasi/api/v1/penawaran/<id>/batal/` (Khusus Donatur pemilik)
  Future<void> batalkanPenawaran(int id) async {
    await _send('POST', '$baseUrl/donasi/api/v1/penawaran/$id/batal/');
  }

  /// `POST /donasi/api/v1/penawaran/<id>/terima/` (Khusus Lembaga)
  Future<Penawaran> terimaPenawaran(int id) async {
    final json = await _send('POST', '$baseUrl/donasi/api/v1/penawaran/$id/terima/');
    return Penawaran.fromJson(json);
  }

  /// `POST /donasi/api/v1/penawaran/<id>/tolak/` (Khusus Lembaga)
  Future<Penawaran> tolakPenawaran(int id) async {
    final json = await _send('POST', '$baseUrl/donasi/api/v1/penawaran/$id/tolak/');
    return Penawaran.fromJson(json);
  }

  /// `POST /donasi/api/v1/penawaran/<id>/selesai/` (Khusus Lembaga)
  Future<Penawaran> selesaikanPenawaran(int id) async {
    final json = await _send('POST', '$baseUrl/donasi/api/v1/penawaran/$id/selesai/');
    return Penawaran.fromJson(json);
  }

  // =========================================================================
  // 3. DASHBOARD LEMBAGA
  // =========================================================================

  /// `GET /donasi/api/v1/lembaga/dashboard/` (Khusus Lembaga Mitra)
  Future<LembagaDashboard> fetchLembagaDashboard() async {
    final json = await _send('GET', '$baseUrl/donasi/api/v1/lembaga/dashboard/');
    return LembagaDashboard.fromJson(json);
  }

  // =========================================================================
  // HELPER HTTP DENGAN COOKIE SESSION
  // =========================================================================

  Future<dynamic> _send(String method, String url, [Map<String, dynamic>? data]) async {
    final req = http.Request(method, Uri.parse(url))
      ..headers.addAll(request.headers)
      ..headers['Content-Type'] = 'application/json; charset=UTF-8';

    if (data != null) {
      req.body = jsonEncode(data);
    }

    final response = await http.Response.fromStream(await req.send());
    final json = response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));

    if (response.statusCode >= 400) {
      if (json is Map<String, dynamic>) {
        if (json.containsKey('detail')) {
          throw DonationApiException(json['detail'].toString());
        }
        // Error validasi field dari DRF
        final firstError = _extractFirstFieldError(json);
        throw DonationApiException(
          firstError ?? 'Periksa kembali isian formulir.',
          json,
        );
      }
      throw DonationApiException('Terjadi kesalahan (${response.statusCode}).');
    }
    return json;
  }

  String? _extractFirstFieldError(Map<String, dynamic> errors) {
    for (final value in errors.values) {
      if (value is List && value.isNotEmpty) {
        return value.first.toString();
      }
      if (value is String && value.isNotEmpty) {
        return value;
      }
    }
    return null;
  }
}
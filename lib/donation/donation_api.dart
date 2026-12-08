import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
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
  // 4. LEMARI DIGITAL
  // =========================================================================

  /// `GET /lemari/api/barang/?sort=usage`
  Future<List<LemariBarangItem>> fetchBarangLemariSaya() async {
    final response = await request.get(
      '$baseUrl/lemari/api/barang/?sort=usage',
    );
    _throwIfError(response);

    // Mendukung respons berupa list langsung atau dibungkus dalam objek.
    final rows = response is List
        ? response
        : response is Map
            ? response['results'] ??
                response['barang'] ??
                response['items'] ??
                response['data']
            : null;

    if (rows is! List) {
      throw DonationApiException(
        'Format daftar barang lemari dari server tidak dikenali.',
      );
    }

    return rows
        .whereType<Map>()
        // Web donasi hanya menawarkan barang yang belum dijual/didonasikan.
        .where((row) => row['status'] == null)
        .map((row) => LemariBarangItem.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  // =========================================================================
  // HELPER HTTP DENGAN COOKIE SESSION
  // =========================================================================

  Future<dynamic> _send(String method, String url, [Map<String, dynamic>? data]) async {
    if (method == 'GET') {
      final json = await request.get(url);
      _throwIfError(json);
      return json;
    }

    if (method == 'POST') {
      final payload = <String, String>{
        if (data != null)
          for (final entry in data.entries)
            if (entry.value != null) entry.key: entry.value.toString(),
      };
      final json = await request.post(url, payload);
      _throwIfError(json);
      return json;
    }

    // PATCH dan DELETE tetap memakai pengiriman HTTP khusus
    // dengan menyertakan cookie sesi dan token CSRF dari CookieRequest.
    final headers = <String, String>{
      ...request.headers,
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
    };

    // Cookie header tidak boleh diatur manual di browser. BrowserClient web
    // mengirim cookie sesi dengan credentials; pada Android/iOS kita salin
    // cookie dari CookieRequest secara eksplisit.
    headers.removeWhere((name, _) => name.toLowerCase() == 'cookie');
    if (!kIsWeb && request.cookies.isNotEmpty) {
      headers['Cookie'] = request.cookies.entries
          .map((e) => '${e.key}=${e.value.value}')
          .join('; ');
    }

    final csrfToken = _extractCsrfToken(headers);
    if (csrfToken != null && csrfToken.isNotEmpty) {
      headers['X-CSRFToken'] = csrfToken;
    }

    final req = http.Request(method, Uri.parse(url))
      ..headers.addAll(headers);

    if (data != null) {
      req.body = jsonEncode(data);
    }

    final client = http.Client();
    if (kIsWeb) {
      // package:http memilih BrowserClient pada Flutter Web. Aktifkan cookie
      // sesi browser agar endpoint lembaga menerima autentikasi.
      (client as dynamic).withCredentials = true;
    }
    late final http.Response response;
    try {
      response = await http.Response.fromStream(await client.send(req));
    } finally {
      client.close();
    }
    final json = response.body.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));

    if (response.statusCode >= 400) {
      _throwIfError(json, response.statusCode);
    }
    return json;
  }

  void _throwIfError(dynamic json, [int? statusCode]) {
    final isHttpError = statusCode != null && statusCode >= 400;

    if (json is Map<String, dynamic>) {
      if (json.containsKey('detail') && json['detail'] != null) {
        if (isHttpError || !json.containsKey('id')) {
          throw DonationApiException(json['detail'].toString());
        }
      }

      if (json['status'] == false || json['success'] == false) {
        final message = json['message'] ?? json['error'] ?? json['detail'];
        throw DonationApiException(
          message?.toString() ?? 'Permintaan gagal diproses.',
          json,
        );
      }

      if (json.containsKey('error') &&
          json['error'] != null &&
          (isHttpError || !json.containsKey('id'))) {
        throw DonationApiException(json['error'].toString(), json);
      }

      if (isHttpError) {
        final firstError = _extractFirstFieldError(json);
        throw DonationApiException(
          firstError ?? 'Periksa kembali isian formulir.',
          json,
        );
      }

      // Deteksi error validasi field DRF (mis. {"field": ["pesan error"]})
      // pada respons CookieRequest yang tidak menyertakan statusCode HTTP.
      if (!json.containsKey('id') &&
          json.isNotEmpty &&
          json.values.every((v) => v is List && v.isNotEmpty)) {
        final firstError = _extractFirstFieldError(json);
        throw DonationApiException(
          firstError ?? 'Periksa kembali isian formulir.',
          json,
        );
      }
    }

    if (isHttpError) {
      throw DonationApiException('Terjadi kesalahan ($statusCode).');
    }
  }

  String? _extractCsrfToken(Map<String, String> headers) {
    final fromCookies = request.cookies['csrftoken']?.value;
    if (fromCookies != null && fromCookies.isNotEmpty) {
      return fromCookies;
    }

    final cookieHeader = headers['Cookie'] ?? headers['cookie'];
    if (cookieHeader == null || cookieHeader.isEmpty) return null;

    for (final part in cookieHeader.split(';')) {
      final trimmed = part.trim();
      if (trimmed.startsWith('csrftoken=')) {
        return trimmed.substring('csrftoken='.length);
      }
    }
    return null;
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

import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../shared/api_config.dart';
import 'models.dart';

export '../shared/api_config.dart' show baseUrl;

/// Ubah error API/jaringan menjadi pesan ramah bahasa Indonesia tanpa membocorkan exception mentah.
String donationErrorMessage(
  Object error, {
  String fallback =
      'Terjadi kesalahan. Periksa koneksi internetmu lalu coba lagi.',
}) {
  if (error is DonationApiException) {
    final msg = error.message.trim();
    if (msg.isNotEmpty) return msg;
  }
  if (error is String && error.trim().isNotEmpty) {
    return error.trim();
  }
  return fallback;
}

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
  Future<List<Kebutuhan>> fetchKebutuhanAktif({
    String q = '',
    String kategori = '',
  }) async {
    final query = Uri(
      queryParameters: {
        if (q.trim().isNotEmpty) 'q': q.trim(),
        if (kategori.trim().isNotEmpty) 'kategori': kategori.trim(),
      },
    ).query;
    final url =
        '$baseUrl/donasi/api/v1/kebutuhan/${query.isEmpty ? '' : '?$query'}';
    final rows = _expectList(
      await _send('GET', url),
      'Format daftar kebutuhan dari server tidak sesuai.',
    );
    return [
      for (final row in rows)
        if (row is Map) Kebutuhan.fromJson(Map<String, dynamic>.from(row)),
    ];
  }

  /// `GET /donasi/api/v1/kebutuhan/<id>/`
  Future<Kebutuhan> fetchKebutuhanDetail(int id) async {
    final map = _expectMap(
      await _send('GET', '$baseUrl/donasi/api/v1/kebutuhan/$id/'),
      'Format detail kebutuhan dari server tidak sesuai.',
    );
    return Kebutuhan.fromJson(map);
  }

  /// `GET /donasi/api/v1/kebutuhan/saya/` (Khusus Lembaga Mitra)
  Future<List<Kebutuhan>> fetchKebutuhanSaya() async {
    final rows = _expectList(
      await _send('GET', '$baseUrl/donasi/api/v1/kebutuhan/saya/'),
      'Format daftar kebutuhan lembaga dari server tidak sesuai.',
    );
    return [
      for (final row in rows)
        if (row is Map) Kebutuhan.fromJson(Map<String, dynamic>.from(row)),
    ];
  }

  /// `POST /donasi/api/v1/kebutuhan/` (Khusus Lembaga Mitra)
  Future<Kebutuhan> createKebutuhan(Map<String, dynamic> data) async {
    final map = _expectMap(
      await _send('POST', '$baseUrl/donasi/api/v1/kebutuhan/', data),
      'Respons pembuatan kebutuhan dari server tidak sesuai.',
    );
    return Kebutuhan.fromJson(map);
  }

  /// `PATCH /donasi/api/v1/kebutuhan/<id>/` (Khusus Lembaga pemilik)
  Future<Kebutuhan> updateKebutuhan(int id, Map<String, dynamic> data) async {
    final map = _expectMap(
      await _send('PATCH', '$baseUrl/donasi/api/v1/kebutuhan/$id/', data),
      'Respons pembaruan kebutuhan dari server tidak sesuai.',
    );
    return Kebutuhan.fromJson(map);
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
    final rows = _expectList(
      await _send('GET', '$baseUrl/donasi/api/v1/penawaran/'),
      'Format daftar penawaran dari server tidak sesuai.',
    );
    return [
      for (final row in rows)
        if (row is Map) Penawaran.fromJson(Map<String, dynamic>.from(row)),
    ];
  }

  /// `GET /donasi/api/v1/penawaran/<id>/`
  Future<Penawaran> fetchPenawaranDetail(int id) async {
    final map = _expectMap(
      await _send('GET', '$baseUrl/donasi/api/v1/penawaran/$id/'),
      'Format detail penawaran dari server tidak sesuai.',
    );
    return Penawaran.fromJson(map);
  }

  /// `POST /donasi/api/v1/penawaran/` (Khusus Donatur)
  Future<Penawaran> createPenawaran(Map<String, dynamic> data) async {
    final map = _expectMap(
      await _send('POST', '$baseUrl/donasi/api/v1/penawaran/', data),
      'Respons pengiriman tawaran dari server tidak sesuai.',
    );
    return Penawaran.fromJson(map);
  }

  /// `POST /donasi/api/v1/penawaran/<id>/batal/` (Khusus Donatur pemilik)
  Future<void> batalkanPenawaran(int id) async {
    // Memakai _sendWithStatus agar status HTTP terbaca: respons 200 berisi
    // {"detail": "...berhasil dibatalkan."} tidak salah dianggap error.
    await _sendWithStatus(
      'POST',
      '$baseUrl/donasi/api/v1/penawaran/$id/batal/',
    );
  }

  /// `POST /donasi/api/v1/penawaran/<id>/terima/` (Khusus Lembaga)
  Future<Penawaran> terimaPenawaran(int id) async {
    final map = _expectMap(
      await _send('POST', '$baseUrl/donasi/api/v1/penawaran/$id/terima/'),
      'Respons penerimaan tawaran dari server tidak sesuai.',
    );
    return Penawaran.fromJson(map);
  }

  /// `POST /donasi/api/v1/penawaran/<id>/tolak/` (Khusus Lembaga)
  Future<Penawaran> tolakPenawaran(int id) async {
    final map = _expectMap(
      await _send('POST', '$baseUrl/donasi/api/v1/penawaran/$id/tolak/'),
      'Respons penolakan tawaran dari server tidak sesuai.',
    );
    return Penawaran.fromJson(map);
  }

  /// `POST /donasi/api/v1/penawaran/<id>/selesai/` (Khusus Lembaga)
  Future<Penawaran> selesaikanPenawaran(int id) async {
    final map = _expectMap(
      await _send('POST', '$baseUrl/donasi/api/v1/penawaran/$id/selesai/'),
      'Respons konfirmasi penerimaan dari server tidak sesuai.',
    );
    return Penawaran.fromJson(map);
  }

  // =========================================================================
  // 3. DASHBOARD LEMBAGA
  // =========================================================================

  /// `GET /donasi/api/v1/lembaga/dashboard/` (Khusus Lembaga Mitra)
  Future<LembagaDashboard> fetchLembagaDashboard() async {
    final map = _expectMap(
      await _send('GET', '$baseUrl/donasi/api/v1/lembaga/dashboard/'),
      'Format ringkasan dashboard lembaga tidak sesuai.',
    );
    return LembagaDashboard.fromJson(map);
  }

  // =========================================================================
  // 4. LEMARI DIGITAL
  // =========================================================================

  /// `GET /lemari/api/barang/?sort=usage`
  Future<List<LemariBarangItem>> fetchBarangLemariSaya() async {
    final dynamic response;
    try {
      response = await request.get('$baseUrl/lemari/api/barang/?sort=usage');
    } on FormatException {
      throw DonationApiException(
        'Server tidak mengembalikan data JSON yang valid. Coba lagi nanti.',
      );
    }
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

  List<dynamic> _expectList(dynamic value, String errorMessage) {
    if (value is List) return value;
    throw DonationApiException(errorMessage);
  }

  Map<String, dynamic> _expectMap(dynamic value, String errorMessage) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw DonationApiException(errorMessage);
  }

  Future<dynamic> _send(
    String method,
    String url, [
    Map<String, dynamic>? data,
  ]) async {
    if (method == 'GET') {
      final dynamic json;
      try {
        json = await request.get(url);
      } on FormatException {
        throw DonationApiException(
          'Server tidak mengembalikan data JSON yang valid. Coba lagi nanti.',
        );
      }
      _throwIfError(json);
      return json;
    }

    if (method == 'POST') {
      final payload = <String, String>{
        if (data != null)
          for (final entry in data.entries)
            if (entry.value != null) entry.key: entry.value.toString(),
      };
      final dynamic json;
      try {
        json = await request.post(url, payload);
      } on FormatException {
        throw DonationApiException(
          'Server tidak mengembalikan data JSON yang valid. Coba lagi nanti.',
        );
      }
      _throwIfError(json);
      return json;
    }

    // PATCH dan DELETE memakai pengiriman HTTP khusus.
    return _sendWithStatus(method, url, data);
  }

  /// Pengiriman HTTP yang membaca status code respons, dengan menyertakan
  /// cookie sesi dan token CSRF dari CookieRequest.
  Future<dynamic> _sendWithStatus(
    String method,
    String url, [
    Map<String, dynamic>? data,
  ]) async {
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

    final req = http.Request(method, Uri.parse(url))..headers.addAll(headers);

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
    dynamic json;
    if (response.bodyBytes.isNotEmpty) {
      try {
        json = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        json = null;
      }
    }

    if (response.statusCode >= 400) {
      _throwIfError(json, response.statusCode);
    }
    if (response.bodyBytes.isNotEmpty && json == null) {
      throw DonationApiException(
        'Server tidak mengembalikan data JSON yang valid. Coba lagi nanti.',
      );
    }
    return json;
  }

  void _throwIfError(dynamic json, [int? statusCode]) {
    final isHttpError = statusCode != null && statusCode >= 400;

    if (json is Map<String, dynamic>) {
      if (json.containsKey('detail') && json['detail'] != null) {
        if (isHttpError || !json.containsKey('id')) {
          throw DonationApiException(
            _translateDetail(json['detail'].toString()),
          );
        }
      }

      if (json['status'] == false || json['success'] == false) {
        final message = json['message'] ?? json['error'] ?? json['detail'];
        throw DonationApiException(
          message != null
              ? _translateDetail(message.toString())
              : 'Permintaan gagal diproses.',
          json,
        );
      }

      if (json.containsKey('error') &&
          json['error'] != null &&
          (isHttpError || !json.containsKey('id'))) {
        throw DonationApiException(
          _translateDetail(json['error'].toString()),
          json,
        );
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
      if (statusCode == 401 || statusCode == 403) {
        throw DonationApiException(
          'Sesi login kamu belum aktif atau tidak memiliki izin untuk aksi ini.',
        );
      }
      if (statusCode == 404) {
        throw DonationApiException('Data donasi yang dicari tidak ditemukan.');
      }
      throw DonationApiException('Terjadi kesalahan ($statusCode).');
    }
  }

  static String _translateDetail(String detail) {
    final lower = detail.toLowerCase();
    if (lower.contains('authentication credentials were not provided') ||
        lower.contains('not authenticated') ||
        lower.contains('invalid token')) {
      return 'Sesi login kamu belum aktif atau sudah berakhir. Silakan masuk kembali.';
    }
    if (lower.contains('you do not have permission')) {
      return 'Kamu tidak memiliki izin untuk melakukan aksi ini.';
    }
    if (lower.contains('csrf')) {
      return 'Sesi keamanan habis. Silakan muat ulang atau masuk kembali.';
    }
    if (lower.contains('not found') ||
        lower.contains('no kebutuhan matches') ||
        lower.contains('no penawaran matches')) {
      return 'Data donasi tidak ditemukan.';
    }
    if (lower.contains('method') && lower.contains('not allowed')) {
      return 'Aksi ini tidak didukung oleh server.';
    }
    return detail;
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

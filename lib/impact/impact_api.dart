// Pemanggilan API Modul Dampak (impact/api.py di repo web)
// Login memakai session cookie dari CookieRequest (pbp_django_auth), sama untuk semua modul
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../shared/api_config.dart';
import 'models.dart';

export '../shared/api_config.dart' show baseUrl;

// Error dari API, mis. belum login (403) atau validasi form (400)
class ImpactApiException implements Exception {
  final String message;
  final Map<String, dynamic> fieldErrors; // {"target": ["Target minimal 1."]}

  ImpactApiException(this.message, [this.fieldErrors = const {}]);

  @override
  String toString() => message;
}

class ImpactApi {
  final CookieRequest request;
  final http.Client? client;

  ImpactApi(this.request, {this.client});

  Future<Dashboard> dashboard(String period) async {
    final json = await _getJson(
      '$baseUrl/dampak/api/dashboard/?periode=$period',
    );
    if (json is! Map<String, dynamic>) {
      throw ImpactApiException('Format data dashboard tidak valid.');
    }
    return Dashboard.fromJson(json);
  }

  // tamu boleh membuka; nama pengguna lain disamarkan oleh server
  Future<Leaderboard> leaderboard(String period) async {
    final json = await _getJson(
      '$baseUrl/dampak/api/peringkat/?periode=$period',
    );
    if (json is! Map<String, dynamic>) {
      throw ImpactApiException('Format data papan peringkat tidak valid.');
    }
    return Leaderboard.fromJson(json);
  }

  // jenis & status: "" = semua (sama dengan filter di web)
  Future<List<Challenge>> challenges({
    String kind = '',
    String status = '',
  }) async {
    final query = Uri(queryParameters: {'jenis': kind, 'status': status}).query;
    final json = await _getJson('$baseUrl/dampak/api/tantangan/?$query');
    if (json is! List) {
      throw ImpactApiException('Format daftar tantangan tidak valid.');
    }
    return [
      for (final row in json)
        if (row is Map) Challenge.fromJson(Map<String, dynamic>.from(row)),
    ];
  }

  Future<dynamic> _getJson(String url) async {
    try {
      final json = await request.get(url);
      _throwIfError(json);
      return json;
    } on FormatException {
      // Misalnya server mengalihkan sesi yang kedaluwarsa ke halaman HTML login.
      throw ImpactApiException(
        'Respons server bukan JSON. Periksa koneksi dan sesi login, lalu coba lagi.',
      );
    }
  }

  Future<Challenge> createChallenge(Map<String, dynamic> data) async {
    final json = await _send('POST', '$baseUrl/dampak/api/tantangan/', data);
    if (json is! Map<String, dynamic>) {
      throw ImpactApiException('Format respons tantangan tidak valid.');
    }
    return Challenge.fromJson(json);
  }

  Future<Challenge> updateChallenge(int id, Map<String, dynamic> data) async {
    final json = await _send(
      'PATCH',
      '$baseUrl/dampak/api/tantangan/$id/',
      data,
    );
    if (json is! Map<String, dynamic>) {
      throw ImpactApiException('Format respons tantangan tidak valid.');
    }
    return Challenge.fromJson(json);
  }

  Future<void> deleteChallenge(int id) async {
    await _send('DELETE', '$baseUrl/dampak/api/tantangan/$id/');
  }

  // Di Flutter Web, BrowserClient butuh withCredentials = true agar cookie sesi ikut terkirim.
  static http.Client _createDefaultClient() {
    final httpClient = http.Client();
    if (kIsWeb) (httpClient as dynamic).withCredentials = true;
    return httpClient;
  }

  // CookieRequest hanya punya get/post, jadi PATCH & DELETE dikirim lewat http
  // dengan header cookie yang sama (session login ikut terkirim)
  Future<dynamic> _send(
    String method,
    String url, [
    Map<String, dynamic>? data,
  ]) async {
    final httpClient = client ?? _createDefaultClient();
    try {
      final req = http.Request(method, Uri.parse(url))
        ..headers.addAll(request.headers)
        ..headers['Content-Type'] = 'application/json; charset=UTF-8';
      if (data != null) req.body = jsonEncode(data);
      final response = await http.Response.fromStream(
        await httpClient.send(req),
      );
      dynamic json;
      try {
        json = response.body.isEmpty
            ? null
            : jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw ImpactApiException(
          'Respons server bukan JSON. Periksa koneksi dan sesi login, lalu coba lagi.',
        );
      }
      if (response.statusCode >= 400) {
        if (json is Map<String, dynamic> && !json.containsKey('detail')) {
          throw ImpactApiException('Periksa kembali isian tantangan.', json);
        }
        _throwIfError(json);
        throw ImpactApiException('Terjadi kesalahan (${response.statusCode}).');
      }
      return json;
    } finally {
      if (client == null) httpClient.close();
    }
  }

  // DRF mengirim {"detail": "..."} untuk 403/404
  void _throwIfError(dynamic json) {
    if (json is Map && json.containsKey('detail')) {
      final detail = json['detail'].toString();
      throw ImpactApiException(
        detail.startsWith('Authentication credentials')
            ? 'Masuk dulu untuk melihat halaman ini.'
            : detail,
      );
    }
  }
}

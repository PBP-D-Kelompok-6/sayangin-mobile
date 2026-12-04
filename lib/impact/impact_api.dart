// Pemanggilan API Modul Dampak (impact/api.py di repo web)
// Login memakai session cookie dari CookieRequest (pbp_django_auth), sama untuk semua modul
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import 'models.dart';

// Alamat situs Django; bisa diganti saat run, mis.
// flutter run --dart-define=BASE_URL=http://10.0.2.2:8000
const String baseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'https://muhammad-ghazi51-sayang-in.pws.cs.ui.ac.id',
);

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
  final http.Client? _client;

  ImpactApi(this.request, {http.Client? client}) : _client = client;

  Future<Dashboard> dashboard(String period) async {
    final json = await _getJson('$baseUrl/dampak/api/dashboard/?periode=$period');
    if (json is! Map<String, dynamic>) {
      throw ImpactApiException('Format data dashboard tidak valid.');
    }
    return Dashboard.fromJson(json);
  }

  // tamu boleh membuka; nama pengguna lain disamarkan oleh server
  Future<Leaderboard> leaderboard(String period) async {
    final json = await _getJson('$baseUrl/dampak/api/peringkat/?periode=$period');
    if (json is! Map<String, dynamic>) {
      throw ImpactApiException('Format data papan peringkat tidak valid.');
    }
    return Leaderboard.fromJson(json);
  }

  // jenis & status: "" = semua (sama dengan filter di web)
  Future<List<Challenge>> challenges({String kind = '', String status = ''}) async {
    final query = Uri(queryParameters: {'jenis': kind, 'status': status}).query;
    final json = await _getJson('$baseUrl/dampak/api/tantangan/?$query');
    if (json is! List) {
      throw ImpactApiException('Format daftar tantangan tidak valid.');
    }
    return [for (final row in json) Challenge.fromJson(row as Map<String, dynamic>)];
  }

  Future<dynamic> _getJson(String url) async {
    try {
      final json = await request.get(url);
      _throwIfError(json);
      return json;
    } on FormatException {
      // Misalnya server mengalihkan sesi yang kedaluwarsa ke halaman HTML login.
      throw ImpactApiException('Respons server bukan JSON. Periksa koneksi dan sesi login, lalu coba lagi.');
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
    final json = await _send('PATCH', '$baseUrl/dampak/api/tantangan/$id/', data);
    if (json is! Map<String, dynamic>) {
      throw ImpactApiException('Format respons tantangan tidak valid.');
    }
    return Challenge.fromJson(json);
  }

  Future<void> deleteChallenge(int id) async {
    await _send('DELETE', '$baseUrl/dampak/api/tantangan/$id/');
  }

  // CookieRequest hanya punya get/post, jadi PATCH & DELETE dikirim lewat http
  // dengan header cookie yang sama (session login ikut terkirim)
  Future<dynamic> _send(String method, String url, [Map<String, dynamic>? data]) async {
    final client = _client ?? http.Client();
    try {
      final req = http.Request(method, Uri.parse(url))
        ..headers.addAll(request.headers)
        ..headers['Content-Type'] = 'application/json; charset=UTF-8';
      if (data != null) req.body = jsonEncode(data);
      final response = await http.Response.fromStream(await client.send(req));
      dynamic json;
      try {
        json = response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw ImpactApiException('Respons server bukan JSON. Periksa koneksi dan sesi login, lalu coba lagi.');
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
      if (_client == null) client.close();
    }
  }

  // DRF mengirim {"detail": "..."} untuk 403/404
  void _throwIfError(dynamic json) {
    if (json is Map && json.containsKey('detail')) {
      throw ImpactApiException(json['detail'].toString());
    }
  }
}

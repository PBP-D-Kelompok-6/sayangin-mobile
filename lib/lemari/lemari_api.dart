// Pemanggilan API Lemari Digital (lemari/api.py di repo web)
// Login memakai session cookie dari CookieRequest (pbp_django_auth), sama untuk semua modul
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';
import 'models.dart';

// Error dari API, mis. belum login (403) atau validasi form (400)
class LemariApiException implements Exception {
  final String message;
  final Map<String, dynamic> fieldErrors; // {"name": ["Isi nama barang."]}

  LemariApiException(this.message, [this.fieldErrors = const {}]);

  @override
  String toString() => message;
}

class LemariApi {
  final CookieRequest request;

  LemariApi(this.request);

  // Header cookie login, dipakai Image.network untuk foto barang (foto hanya untuk pemiliknya)
  Map<String, String> get photoHeaders => request.headers;

  // sort: listed | usage | category; tab: "" (semua) | dijual | didonasikan (sama dengan web)
  Future<List<WardrobeItem>> items({String sort = 'listed', String tab = ''}) async {
    final json = await request.get('$baseUrl/lemari/api/barang/?sort=$sort&tab=$tab');
    _throwIfError(json);
    return [for (final row in json) WardrobeItem.fromJson(row)];
  }

  Future<WardrobeItem> item(int id) async {
    final json = await request.get('$baseUrl/lemari/api/barang/$id/');
    _throwIfError(json);
    return WardrobeItem.fromJson(json);
  }

  Future<LemariSummary> summary() async {
    final json = await request.get('$baseUrl/lemari/api/ringkasan/');
    _throwIfError(json);
    return LemariSummary.fromJson(json);
  }

  Future<WardrobeItem> createItem(Map<String, dynamic> data) async {
    return WardrobeItem.fromJson(await _send('POST', '$baseUrl/lemari/api/barang/', data));
  }

  Future<WardrobeItem> updateItem(int id, Map<String, dynamic> data) async {
    return WardrobeItem.fromJson(await _send('PATCH', '$baseUrl/lemari/api/barang/$id/', data));
  }

  Future<void> deleteItem(int id) async {
    await _send('DELETE', '$baseUrl/lemari/api/barang/$id/');
  }

  Future<WardrobeItem> toggleReminder(int id) async {
    return WardrobeItem.fromJson(await _send('POST', '$baseUrl/lemari/api/barang/$id/toggle-reminder/'));
  }

  // CookieRequest hanya punya get/post (form), jadi JSON, PATCH & DELETE dikirim lewat http
  // dengan header cookie yang sama (session login ikut terkirim)
  Future<dynamic> _send(String method, String url, [Map<String, dynamic>? data]) async {
    final req = http.Request(method, Uri.parse(url))
      ..headers.addAll(request.headers)
      ..headers['Content-Type'] = 'application/json; charset=UTF-8';
    if (data != null) req.body = jsonEncode(data);
    final response = await http.Response.fromStream(await req.send());
    final json = response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 400) {
      if (json is Map<String, dynamic> && !json.containsKey('detail')) {
        throw LemariApiException('Periksa kembali isian barang.', json);
      }
      _throwIfError(json);
      throw LemariApiException('Terjadi kesalahan (${response.statusCode}).');
    }
    return json;
  }

  // DRF mengirim {"detail": "..."} untuk 403/404
  void _throwIfError(dynamic json) {
    if (json is Map && json.containsKey('detail')) {
      throw LemariApiException(json['detail'].toString());
    }
  }
}

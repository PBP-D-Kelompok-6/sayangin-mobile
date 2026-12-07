// Pemanggilan API Lemari Digital (lemari/api.py di repo web)
// Login memakai session cookie dari CookieRequest (pbp_django_auth), sama untuk semua modul
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../shared/api_config.dart';
import 'models.dart';

// Ubah error API/jaringan menjadi pesan ramah bahasa Indonesia tanpa membocorkan exception mentah.
String lemariErrorMessage(
  Object error, {
  String fallback =
      'Terjadi kesalahan. Periksa koneksi internetmu lalu coba lagi.',
}) {
  if (error is LemariApiException) {
    final msg = error.message.trim();
    if (msg.isNotEmpty) return msg;
  }
  if (error is String && error.trim().isNotEmpty) {
    return error.trim();
  }
  return fallback;
}

// Error dari API, mis. belum login (403) atau validasi form (400)
class LemariApiException implements Exception {
  final String message;
  final Map<String, dynamic> fieldErrors; // {"name": ["Isi nama barang."]}

  LemariApiException(this.message, [this.fieldErrors = const {}]);

  // pesan pertama untuk satu field, mis. fieldError('name')
  String? fieldError(String field) {
    final errors = fieldErrors[field];
    if (errors is List && errors.isNotEmpty) return errors.first.toString();
    return errors?.toString();
  }

  @override
  String toString() => message;
}

// Foto yang dipilih dari galeri, belum diunggah
class PickedPhoto {
  final Uint8List bytes;
  final String name; // mis. "IMG_0012.jpg"

  PickedPhoto(this.bytes, this.name);
}

class LemariApi {
  final CookieRequest request;

  LemariApi(this.request);

  // Client untuk request di luar CookieRequest (JSON, PATCH, DELETE, upload, foto).
  // Di HP: cookie login dikirim lewat header dari CookieRequest.
  // Di web: browser yang mengirim cookie, asal withCredentials = true (sama seperti di pbp_django_auth).
  static final http.Client _client = _makeClient();

  static http.Client _makeClient() {
    final client = http.Client();
    if (kIsWeb) (client as dynamic).withCredentials = true;
    return client;
  }

  // sort: listed | usage | category; tab: "" (semua) | dijual | didonasikan (sama dengan web)
  Future<List<WardrobeItem>> items({
    String sort = 'listed',
    String tab = '',
  }) async {
    final json = await _get('$baseUrl/lemari/api/barang/?sort=$sort&tab=$tab');
    _throwIfError(json);
    if (json is! List) {
      throw LemariApiException(
        'Format daftar barang dari server tidak sesuai.',
      );
    }
    return [
      for (final row in json)
        if (row is Map) WardrobeItem.fromJson(Map<String, dynamic>.from(row)),
    ];
  }

  Future<WardrobeItem> item(int id) async {
    final json = await _get('$baseUrl/lemari/api/barang/$id/');
    _throwIfError(json);
    if (json is! Map) {
      throw LemariApiException(
        'Format detail barang dari server tidak sesuai.',
      );
    }
    return WardrobeItem.fromJson(Map<String, dynamic>.from(json));
  }

  Future<LemariSummary> summary() async {
    final json = await _get('$baseUrl/lemari/api/ringkasan/');
    _throwIfError(json);
    if (json is! Map) {
      throw LemariApiException(
        'Format ringkasan lemari dari server tidak sesuai.',
      );
    }
    return LemariSummary.fromJson(Map<String, dynamic>.from(json));
  }

  // Tambah (id == null) atau ubah barang. Kalau ada foto baru, dikirim sebagai multipart.
  Future<WardrobeItem> saveItem(
    Map<String, String> fields, {
    int? id,
    PickedPhoto? photo,
  }) async {
    final url = id == null
        ? '$baseUrl/lemari/api/barang/'
        : '$baseUrl/lemari/api/barang/$id/';
    final method = id == null ? 'POST' : 'PATCH';
    final dynamic json;
    if (photo == null) {
      json = await _send(method, url, fields);
    } else {
      final req = http.MultipartRequest(method, Uri.parse(url))
        ..headers.addAll(_cookieHeaders)
        ..fields.addAll(fields)
        ..files.add(
          http.MultipartFile.fromBytes(
            'photo',
            photo.bytes,
            filename: photo.name,
            contentType: _imageType(photo.name),
          ),
        );
      json = _handle(await http.Response.fromStream(await _client.send(req)));
    }
    if (json is! Map) {
      throw LemariApiException('Respons penyimpanan barang tidak valid.');
    }
    final saved = WardrobeItem.fromJson(Map<String, dynamic>.from(json));
    if (saved.photoUrl != null) {
      _photoCache.remove(saved.photoUrl); // foto lama jangan dipakai lagi
    }
    return saved;
  }

  // Jual barang di Marketplace (sama dengan halaman /lemari/jual/ di web)
  Future<SellForm> sellForm(int id) async {
    final json = await _get('$baseUrl/lemari/api/barang/$id/jual/');
    _throwIfError(json);
    if (json is! Map) {
      throw LemariApiException(
        'Format formulir jual dari server tidak sesuai.',
      );
    }
    return SellForm.fromJson(Map<String, dynamic>.from(json));
  }

  // Tanpa foto: foto barang di lemari yang dipakai. Dengan foto (maks 4): dikirim multipart "photos".
  Future<SellResult> sell(
    int id,
    Map<String, String> fields, {
    List<PickedPhoto> photos = const [],
  }) async {
    final url = '$baseUrl/lemari/api/barang/$id/jual/';
    final dynamic json;
    if (photos.isEmpty) {
      json = await _send('POST', url, fields);
    } else {
      final req = http.MultipartRequest('POST', Uri.parse(url))
        ..headers.addAll(_cookieHeaders)
        ..fields.addAll(fields)
        ..files.addAll([
          for (final photo in photos)
            http.MultipartFile.fromBytes(
              'photos',
              photo.bytes,
              filename: photo.name,
              contentType: _imageType(photo.name),
            ),
        ]);
      json = _handle(await http.Response.fromStream(await _client.send(req)));
    }
    if (json is! Map) {
      throw LemariApiException('Respons penayangan barang tidak valid.');
    }
    return SellResult.fromJson(Map<String, dynamic>.from(json));
  }

  Future<void> deleteItem(int id, {String? photoUrl}) async {
    await _send('DELETE', '$baseUrl/lemari/api/barang/$id/');
    if (photoUrl != null) {
      _photoCache.remove(photoUrl);
    }
  }

  Future<WardrobeItem> toggleReminder(int id) async {
    final json = await _send(
      'POST',
      '$baseUrl/lemari/api/barang/$id/toggle-reminder/',
    );
    if (json is! Map) {
      throw LemariApiException('Respons pengingat dari server tidak valid.');
    }
    return WardrobeItem.fromJson(Map<String, dynamic>.from(json));
  }

  // Foto barang hanya bisa dibuka pemiliknya, jadi diunduh dengan cookie login lalu ditampilkan
  // dengan Image.memory (Image.network di web tidak mengirim cookie).
  static final Map<String, Future<Uint8List>> _photoCache = {};

  /// Bersihkan cache foto privat saat sesi pengguna berganti/keluar.
  static void clearPhotoCache() => _photoCache.clear();

  Future<Uint8List> photoBytes(String url) {
    return _photoCache.putIfAbsent(url, () async {
      try {
        final response = await _client.get(
          Uri.parse(url),
          headers: _cookieHeaders,
        );
        if (response.statusCode != 200) {
          throw LemariApiException(
            'Foto tidak bisa dimuat (${response.statusCode}).',
          );
        }
        return response.bodyBytes;
      } catch (_) {
        _photoCache.remove(url); // jangan simpan Future gagal di cache
        rethrow;
      }
    });
  }

  // header cookie dari CookieRequest (di web kosong; browser yang mengirim cookie)
  Map<String, String> get _cookieHeaders => {
    for (final entry in request.headers.entries)
      if (entry.key.toLowerCase() == 'cookie') entry.key: entry.value,
  };

  static MediaType _imageType(String name) {
    final ext = name.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      'gif' => MediaType('image', 'gif'),
      _ => MediaType('image', 'jpeg'),
    };
  }

  Future<dynamic> _get(String url) async {
    try {
      return await request.get(url);
    } on FormatException {
      throw LemariApiException(
        'Server tidak mengembalikan data JSON yang valid. Coba lagi nanti.',
      );
    }
  }

  Future<dynamic> _send(
    String method,
    String url, [
    Map<String, dynamic>? data,
  ]) async {
    final req = http.Request(method, Uri.parse(url))
      ..headers.addAll(_cookieHeaders)
      ..headers['Content-Type'] = 'application/json; charset=UTF-8';
    if (data != null) req.body = jsonEncode(data);
    return _handle(await http.Response.fromStream(await _client.send(req)));
  }

  dynamic _handle(http.Response response) {
    dynamic json;
    if (response.bodyBytes.isNotEmpty) {
      try {
        json = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        json = null;
      }
    }
    if (response.statusCode >= 400) {
      if (json is Map<String, dynamic> && !json.containsKey('detail')) {
        throw LemariApiException('Periksa kembali isianmu.', json);
      }
      _throwIfError(json);
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw LemariApiException(
          'Sesi login kamu belum aktif atau tidak memiliki izin untuk aksi ini.',
        );
      }
      if (response.statusCode == 404) {
        throw LemariApiException('Data yang kamu cari tidak ditemukan.');
      }
      throw LemariApiException('Terjadi kesalahan (${response.statusCode}).');
    }
    if (response.bodyBytes.isNotEmpty && json == null) {
      throw LemariApiException(
        'Server tidak mengembalikan data JSON yang valid. Coba lagi nanti.',
      );
    }
    return json;
  }

  // DRF mengirim {"detail": "..."} untuk 401/403/404; terjemahkan pesan baku bahasa Inggris ke bahasa Indonesia.
  void _throwIfError(dynamic json) {
    if (json is Map && json.containsKey('detail')) {
      throw LemariApiException(_translateDetail(json['detail'].toString()));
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
      return 'Kamu tidak memiliki izin untuk mengakses fitur atau barang ini.';
    }
    if (lower.contains('csrf')) {
      return 'Sesi keamanan habis. Silakan muat ulang atau masuk kembali.';
    }
    if (lower.contains('not found') ||
        lower.contains('no wardrobeitem matches')) {
      return 'Barang tidak ditemukan di lemarimu.';
    }
    if (lower.contains('method') && lower.contains('not allowed')) {
      return 'Aksi ini tidak didukung oleh server.';
    }
    return detail;
  }
}

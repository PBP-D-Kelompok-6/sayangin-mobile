// Pemanggilan API Modul Marketplace (marketplace/api.py di repo web)
// Login memakai session cookie dari CookieRequest (pbp_django_auth), sama untuk semua modul
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../shared/api_config.dart';
import 'models.dart';

// Error dari API, mis. belum login (403) atau barang sudah terjual (404)
class MarketplaceApiException implements Exception {
  final String message;
  final Map<String, List<String>>
  fieldErrors; // form jual barang: {"price": ["Isi harga, minimal Rp1.000."]}
  final bool requiresLogin;

  MarketplaceApiException(
    this.message, [
    this.fieldErrors = const {},
    this.requiresLogin = false,
  ]);

  @override
  String toString() => message;
}

// Foto yang dipilih dari galeri, siap dikirim multipart
class PickedPhoto {
  final Uint8List bytes;
  final String name;

  PickedPhoto(this.bytes, this.name);
}

class MarketplaceApi {
  final CookieRequest request;

  // Di web browser yang mengirim cookie, asal withCredentials = true (sama dengan lemari_api.dart)
  static final http.Client _client = () {
    final client = http.Client();
    if (kIsWeb) (client as dynamic).withCredentials = true;
    return client;
  }();

  MarketplaceApi(this.request);

  // Filter sama dengan web; nilai kosong = tanpa filter. kondisi & ukuran boleh lebih dari satu.
  Future<Catalog> catalog({
    String q = '',
    String category = '',
    Set<String> conditions = const {},
    Set<String> sizes = const {},
    String min = '',
    String max = '',
    String sort = 'terbaru',
    String seller = '',
  }) async {
    final query = Uri(
      queryParameters: {
        'q': q,
        'kategori': category,
        'kondisi': conditions.toList(),
        'ukuran': sizes.toList(),
        'min': min,
        'maks': max,
        'urut': sort,
        'penjual': seller,
      },
    ).query;
    return Catalog.fromJson(
      _check(await request.get('$baseUrl/marketplace/api/katalog/?$query')),
    );
  }

  Future<Product> product(int id) async {
    return Product.fromJson(
      _check(await request.get('$baseUrl/marketplace/api/katalog/$id/')),
    );
  }

  Future<Cart> cart() async {
    return Cart.fromJson(
      _check(await request.get('$baseUrl/marketplace/api/keranjang/')),
    );
  }

  Future<Cart> addToCart(int productId) async {
    return Cart.fromJson(
      _check(
        await request.post('$baseUrl/marketplace/api/keranjang/', {
          'product': '$productId',
        }),
      ),
    );
  }

  // CookieRequest tidak punya delete, jadi dikirim lewat http dengan cookie session yang sama
  Future<Cart> removeFromCart(int productId) async {
    return Cart.fromJson(
      await _send(
        http.Request(
          'DELETE',
          Uri.parse('$baseUrl/marketplace/api/keranjang/$productId/'),
        ),
      ),
    );
  }

  // Pilihan checkout: alamat, kurir + ongkir per penjual, metode bayar.
  // Untuk alamat baru, kirim city supaya ongkir dihitung ke kota tujuan.
  Future<Checkout> checkout({int? addressId, String city = ''}) async {
    final query = addressId != null
        ? '?address_id=$addressId'
        : city.isNotEmpty
        ? '?${Uri(queryParameters: {'city': city}).query}'
        : '';
    return Checkout.fromJson(
      _check(await request.get('$baseUrl/marketplace/api/checkout/$query')),
    );
  }

  // data: address_id (atau recipient, phone, address, city), courier_<id penjual>, payment
  // Mengembalikan id pesanan yang dibuat (satu per penjual)
  Future<List<int>> pay(Map<String, String> data) async {
    final json = _check(
      await request.post('$baseUrl/marketplace/api/checkout/', data),
    );
    return [for (final id in json['orders']) id as int];
  }

  Future<List<Order>> orders() async {
    final json = _check(await request.get('$baseUrl/marketplace/api/pesanan/'));
    return [for (final row in json) Order.fromJson(row)];
  }

  Future<Order> order(int id) async {
    return Order.fromJson(
      _check(await request.get('$baseUrl/marketplace/api/pesanan/$id/')),
    );
  }

  // "Pesanan diterima" (pembeli, action confirm) atau "Tandai dikemas/dikirim/tiba" (penjual, action advance)
  Future<Order> orderAction(int id, String action) async {
    return Order.fromJson(
      _check(
        await request.post('$baseUrl/marketplace/api/pesanan/$id/', {
          'action': action,
        }),
      ),
    );
  }

  // ---------- Jualanku (penjual) ----------

  Future<SellerDashboard> myProducts() async {
    return SellerDashboard.fromJson(
      _check(await request.get('$baseUrl/marketplace/api/jualanku/')),
    );
  }

  // Tambah (id null) atau ubah barang. fields sama dengan form web; action "draft" = simpan draf.
  // Tanpa foto baru saat mengubah = foto lama tetap.
  Future<Product> saveProduct(
    Map<String, String> fields,
    List<PickedPhoto> photos, {
    int? id,
  }) async {
    final url = '$baseUrl/marketplace/api/jualanku/${id == null ? '' : '$id/'}';
    final req = http.MultipartRequest('POST', Uri.parse(url))
      ..fields.addAll(fields)
      ..files.addAll([
        for (final p in photos)
          http.MultipartFile.fromBytes(
            'photos',
            p.bytes,
            filename: p.name,
            contentType: _imageType(p.name),
          ),
      ]);
    return Product.fromJson(await _send(req));
  }

  Future<void> deleteProduct(int id) async {
    await _send(
      http.Request(
        'DELETE',
        Uri.parse('$baseUrl/marketplace/api/jualanku/$id/'),
      ),
    );
  }

  static MediaType _imageType(String name) =>
      switch (name.split('.').last.toLowerCase()) {
        'png' => MediaType('image', 'png'),
        'webp' => MediaType('image', 'webp'),
        'gif' => MediaType('image', 'gif'),
        _ => MediaType('image', 'jpeg'),
      };

  // Kirim lewat http biasa (DELETE / multipart) dengan cookie session yang sama dengan CookieRequest
  Future<dynamic> _send(http.BaseRequest req) async {
    req.headers.addAll(request.headers);
    final response = await http.Response.fromStream(await _client.send(req));
    if (response.body.isEmpty) {
      if (response.statusCode >= 400) {
        throw MarketplaceApiException(
          'Terjadi kesalahan (${response.statusCode}).',
        );
      }
      return null;
    }
    final dynamic json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // mis. error 500 berupa halaman HTML, bukan JSON
      throw MarketplaceApiException(
        'Terjadi kesalahan (${response.statusCode}).',
      );
    }
    if (response.statusCode == 400 &&
        json is Map &&
        !json.containsKey('detail')) {
      final errors = parseFieldErrors(json);
      final nonField = errors['non_field_errors']?.join(' ');
      throw MarketplaceApiException(
        nonField != null && nonField.isNotEmpty
            ? nonField
            : 'Periksa kembali isianmu.',
        errors,
      );
    }
    _check(json);
    if (response.statusCode >= 400) {
      throw MarketplaceApiException(
        'Terjadi kesalahan (${response.statusCode}).',
      );
    }
    return json;
  }

  // Memetakan respons validasi 400 DRF menjadi {field: [pesan...]},
  // aman bila nilai berupa List, String, atau Map bersarang.
  static Map<String, List<String>> parseFieldErrors(
    Map<dynamic, dynamic> json,
  ) {
    List<String> flatten(dynamic value) => switch (value) {
      null => const [],
      List list => [for (final item in list) ...flatten(item)],
      Map map => [for (final entry in map.values) ...flatten(entry)],
      _ => ['$value'],
    };
    return {
      for (final e in json.entries)
        if (flatten(e.value) case final msgs when msgs.isNotEmpty)
          '${e.key}': msgs,
    };
  }

  // DRF mengirim {"detail": "..."} untuk 400/403/404
  dynamic _check(dynamic json) {
    if (json is Map && json.containsKey('detail')) {
      final detail = json['detail'].toString();
      // 403 bawaan DRF berbahasa Inggris; diganti supaya jelas bagi pengguna
      final authError = detail.startsWith('Authentication credentials');
      throw MarketplaceApiException(
        authError ? 'Masuk dulu untuk melihat halaman ini.' : detail,
        const {},
        authError,
      );
    }
    return json;
  }
}

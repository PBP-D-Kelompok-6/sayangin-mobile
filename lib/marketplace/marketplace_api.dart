// Pemanggilan API Modul Marketplace (marketplace/api.py di repo web)
// Login memakai session cookie dari CookieRequest (pbp_django_auth), sama untuk semua modul
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../shared/api_config.dart';
import 'models.dart';

// Error dari API, mis. belum login (403) atau barang sudah terjual (404)
class MarketplaceApiException implements Exception {
  final String message;

  MarketplaceApiException(this.message);

  @override
  String toString() => message;
}

class MarketplaceApi {
  final CookieRequest request;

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
  }) async {
    final query = Uri(queryParameters: {
      'q': q,
      'kategori': category,
      'kondisi': conditions.toList(),
      'ukuran': sizes.toList(),
      'min': min,
      'maks': max,
      'urut': sort,
    }).query;
    return Catalog.fromJson(_check(await request.get('$baseUrl/marketplace/api/katalog/?$query')));
  }

  Future<Product> product(int id) async {
    return Product.fromJson(_check(await request.get('$baseUrl/marketplace/api/katalog/$id/')));
  }

  Future<Cart> cart() async {
    return Cart.fromJson(_check(await request.get('$baseUrl/marketplace/api/keranjang/')));
  }

  Future<Cart> addToCart(int productId) async {
    return Cart.fromJson(_check(await request.post('$baseUrl/marketplace/api/keranjang/', {'product': '$productId'})));
  }

  // CookieRequest tidak punya delete, jadi dikirim lewat http dengan cookie session yang sama
  Future<Cart> removeFromCart(int productId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/marketplace/api/keranjang/$productId/'),
      headers: request.headers,
    );
    final dynamic json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // mis. error 500 berupa halaman HTML, bukan JSON
      throw MarketplaceApiException('Terjadi kesalahan (${response.statusCode}).');
    }
    _check(json);
    if (response.statusCode >= 400) {
      throw MarketplaceApiException('Terjadi kesalahan (${response.statusCode}).');
    }
    return Cart.fromJson(json);
  }

  // Pilihan checkout: alamat, kurir + ongkir per penjual, metode bayar.
  // Untuk alamat baru, kirim city supaya ongkir dihitung ke kota tujuan.
  Future<Checkout> checkout({int? addressId, String city = ''}) async {
    final query = addressId != null
        ? '?address_id=$addressId'
        : city.isNotEmpty
            ? '?${Uri(queryParameters: {'city': city}).query}'
            : '';
    return Checkout.fromJson(_check(await request.get('$baseUrl/marketplace/api/checkout/$query')));
  }

  // data: address_id (atau recipient, phone, address, city), courier_<id penjual>, payment
  // Mengembalikan id pesanan yang dibuat (satu per penjual)
  Future<List<int>> pay(Map<String, String> data) async {
    final json = _check(await request.post('$baseUrl/marketplace/api/checkout/', data));
    return [for (final id in json['orders']) id as int];
  }

  Future<List<Order>> orders() async {
    final json = _check(await request.get('$baseUrl/marketplace/api/pesanan/'));
    return [for (final row in json) Order.fromJson(row)];
  }

  Future<Order> order(int id) async {
    return Order.fromJson(_check(await request.get('$baseUrl/marketplace/api/pesanan/$id/')));
  }

  // DRF mengirim {"detail": "..."} untuk 400/403/404
  dynamic _check(dynamic json) {
    if (json is Map && json.containsKey('detail')) {
      final detail = json['detail'].toString();
      // 403 bawaan DRF berbahasa Inggris; diganti supaya jelas bagi pengguna
      throw MarketplaceApiException(
          detail.startsWith('Authentication credentials') ? 'Masuk dulu untuk melihat halaman ini.' : detail);
    }
    return json;
  }
}

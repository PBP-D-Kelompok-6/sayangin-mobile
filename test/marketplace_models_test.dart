import 'package:flutter_test/flutter_test.dart';
import 'package:sayangin_mobile/marketplace/marketplace_api.dart';
import 'package:sayangin_mobile/marketplace/models.dart';

// Memastikan JSON dari /marketplace/api/... (marketplace/api.py di repo web) bisa dibaca model Marketplace.
const productJson = {
  'id': 1,
  'name': 'Blazer wol abu',
  'price': 185000,
  'price_label': 'Rp185.000',
  'category': 'atasan',
  'category_label': 'Atasan',
  'condition': 'terawat',
  'condition_label': 'Terawat',
  'size': 'M',
  'city': 'Jakarta',
  'seller': 'nadia',
  'photo': 'http://x/static/blazer.jpg',
};

void main() {
  test('Catalog.fromJson: daftar barang dan pilihan kategori', () {
    final catalog = Catalog.fromJson({
      'count': 1,
      'results': [productJson],
      'categories': [
        {'value': 'atasan', 'label': 'Atasan'},
      ],
      'conditions': [],
    });
    expect(catalog.products.single.priceLabel, 'Rp185.000');
    expect(catalog.products.single.photos, [
      'http://x/static/blazer.jpg',
    ]); // daftar tanpa galeri: foto utama
    expect(catalog.categories.single.label, 'Atasan');
  });

  test('Product.fromJson: detail barang', () {
    final product = Product.fromJson({
      ...productJson,
      'description': 'Wol',
      'condition_note': '',
      'used_duration': '2 tahun',
      'weight_grams': 500,
      'photos': ['a', 'b'],
      'in_cart': true,
    });
    expect(product.photos, ['a', 'b']);
    expect(product.inCart, isTrue);
  });

  test('Cart.fromJson: dikelompokkan per penjual', () {
    final cart = Cart.fromJson({
      'count': 1,
      'subtotal': 185000,
      'subtotal_label': 'Rp185.000',
      'groups': [
        {
          'seller': 'nadia',
          'items': [productJson],
        },
      ],
    });
    expect(cart.groups.single.seller, 'nadia');
    expect(cart.groups.single.items.single.id, 1);
  });

  test('Order.fromJson: daftar dan detail pesanan', () {
    final order = Order.fromJson({
      'id': 1,
      'code': 'SYG-00001',
      'status': 'dibayar',
      'status_label': 'Pembayaran diterima',
      'seller': 'nadia',
      'buyer': 'ira',
      'courier_label': 'Reguler · 2–4 hari',
      'payment_label': 'Transfer bank',
      'subtotal': 185000,
      'shipping_cost': 15000,
      'total': 200000,
      'created_at': '2026-11-18T03:00:00Z',
      'items': [
        {
          'product_id': 1,
          'name': 'Blazer wol abu',
          'price': 185000,
          'photo': 'http://x/a.jpg',
        },
      ],
      'recipient': 'Ira',
      'address': 'Jl. Margonda',
      'city': 'Depok',
      'tracking_number': '',
      'eta': '20–22 Nov',
      'steps': [
        {
          'label': 'Pembayaran diterima',
          'meta': '18 Nov, 10.00',
          'done': true,
          'now': false,
        },
      ],
    });
    expect(order.total, 200000);
    expect(order.steps.single.done, isTrue);
    expect(order.items.single.name, 'Blazer wol abu');
  });

  test('Checkout.fromJson: alamat, kurir per penjual, metode bayar', () {
    final product = {
      'id': 1,
      'name': 'Blazer wol abu',
      'price': 185000,
      'price_label': 'Rp185.000',
      'category': 'atasan',
      'category_label': 'Atasan',
      'condition_label': 'Bekas, terawat',
      'city': 'Jakarta',
      'seller': 'nadia',
      'photo': 'http://x/blazer.jpg',
    };
    final checkout = Checkout.fromJson({
      'address': {
        'address_id': 3,
        'label_display': 'Rumah',
        'recipient': 'Ira',
        'phone': '0812',
        'address': 'Jl. Margonda 1',
        'city': 'Depok',
      },
      'addresses': [],
      'groups': [
        {
          'seller_id': 7,
          'seller': 'nadia',
          'items': [product],
          'couriers': [
            {'value': 'reguler', 'label': 'Reguler · 2–4 hari', 'cost': 15000},
          ],
        },
      ],
      'payments': [
        {'value': 'transfer', 'label': 'Transfer bank'},
      ],
      'subtotal': 185000,
    });
    expect(checkout.address!.id, 3);
    expect(checkout.groups.single.sellerId, 7);
    expect(checkout.groups.single.couriers.single.cost, 15000);
    expect(checkout.payments.single.value, 'transfer');

    expect(
      Checkout.fromJson({
        'address': null,
        'addresses': [],
        'groups': [],
        'payments': [],
        'subtotal': 0,
      }).address,
      isNull,
    );
  });

  test('Product.fromJson: draf dengan field null/kosong tidak crash', () {
    final draft = Product.fromJson({
      'id': 9,
      'name': 'Draf jaket',
      'price': null,
      'price_label': null,
      'category': null,
      'category_label': null,
      'condition': null,
      'condition_label': null,
      'size': null,
      'city': null,
      'seller': 'ira',
      'photo': null,
      'is_draft': true,
      'is_mine': true,
    });
    expect(draft.id, 9);
    expect(draft.price, 0);
    expect(draft.photo, isEmpty);
    expect(draft.photos, isEmpty);
    expect(draft.isDraft, isTrue);
    expect(draft.isMine, isTrue);
    expect(draft.isSold, isFalse);
  });

  test(
    'SellerDashboard.fromJson: barang, draf, pesanan masuk, dan pilihan form',
    () {
      final dashboard = SellerDashboard.fromJson({
        'available': [productJson],
        'drafts': [
          {
            'id': 2,
            'name': 'Draf tas',
            'price': null,
            'photo': '',
            'is_draft': true,
          },
        ],
        'sold': [],
        'to_handle': [
          {
            'id': 5,
            'code': 'SYG-00005',
            'status': 'dibayar',
            'status_label': 'Pembayaran diterima',
            'seller': 'ira',
            'buyer': 'nadia',
            'courier_label': 'Reguler',
            'payment_label': 'Transfer',
            'subtotal': 185000,
            'shipping_cost': 15000,
            'total': 200000,
            'created_at': '2026-11-18T03:00:00Z',
            'items': [],
            'is_seller': true,
            'next_action': {'action': 'advance', 'label': 'Tandai dikemas'},
          },
        ],
        'sale_counts': [
          {'label': 'Dibayar', 'count': 1},
        ],
        'categories': [
          {'value': 'atasan', 'label': 'Atasan'},
        ],
        'conditions': [
          {'value': 'terawat', 'label': 'Terawat'},
        ],
        'sizes': ['S', 'M', 'L'],
      });
      expect(dashboard.available, hasLength(1));
      expect(dashboard.drafts.single.isDraft, isTrue);
      expect(dashboard.drafts.single.photos, isEmpty);
      expect(dashboard.toHandle.single.isSeller, isTrue);
      expect(dashboard.toHandle.single.nextAction, (
        'advance',
        'Tandai dikemas',
      ));
      expect(dashboard.saleCounts.single, ('Dibayar', 1));
      expect(dashboard.sizes, ['S', 'M', 'L']);
    },
  );

  test('MarketplaceApi.parseFieldErrors: aman untuk List, String, Map bersarang, dan null', () {
    final errors = MarketplaceApi.parseFieldErrors({
      'price': ['Minimal Rp1.000.'],
      'city': 'Kota wajib diisi.',
      'address': {
        'postal': ['Kode pos tidak valid.'],
      },
      'photos': [],
      'empty': null,
    });
    expect(errors, {
      'price': ['Minimal Rp1.000.'],
      'city': ['Kota wajib diisi.'],
      'address': ['Kode pos tidak valid.'],
    });
  });

  test('Order.statusShort & MarketplaceApiException.requiresLogin', () {
    final order = Order.fromJson({
      'id': 10,
      'code': 'SYG-00010',
      'status': 'dikirim',
      'status_label': 'Pesanan sedang dikirim',
      'seller': 'nadia',
      'courier_label': 'Reguler',
      'payment_label': 'Transfer',
      'subtotal': 100000,
      'shipping_cost': 15000,
      'total': 115000,
      'created_at': '2026-11-18T03:00:00Z',
      'items': [],
    });
    expect(order.statusShort, 'Dikirim');
    expect(order.nextAction, isNull);

    final authErr = MarketplaceApiException('Masuk dulu', const {}, true);
    expect(authErr.requiresLogin, isTrue);
    expect(MarketplaceApiException('Error lain').requiresLogin, isFalse);
  });
}

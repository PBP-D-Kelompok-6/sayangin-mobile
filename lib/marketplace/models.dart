// Model Dart untuk JSON dari /marketplace/api/... (marketplace/api.py di repo web)

class Product {
  final int id;
  final String name;
  final int price;
  final String priceLabel; // "Rp185.000", diformat server supaya sama dengan web
  final String category;
  final String categoryLabel;
  final String condition;
  final String conditionLabel;
  final String size;
  final String city;
  final String seller;
  final String photo;

  // Hanya ada di detail barang (/api/katalog/<id>/)
  final String description;
  final String conditionNote;
  final String usedDuration;
  final List<String> photos;
  final bool inCart;
  final int? weightGrams;
  final bool isMine; // barang milik yang sedang login: tampil Edit/Hapus, bukan keranjang

  // Hanya ada di Jualanku (/api/jualanku/)
  final bool isDraft;
  final bool isSold;

  Product.fromJson(Map<String, dynamic> json)
      : id = json['id'],
        name = json['name'],
        price = json['price'],
        priceLabel = json['price_label'],
        category = json['category'],
        categoryLabel = json['category_label'],
        condition = json['condition'] ?? '',
        conditionLabel = json['condition_label'],
        size = json['size'] ?? '',
        city = json['city'],
        seller = json['seller'],
        photo = json['photo'],
        description = json['description'] ?? '',
        conditionNote = json['condition_note'] ?? '',
        usedDuration = json['used_duration'] ?? '',
        photos = [for (final p in json['photos'] ?? [json['photo']]) p as String],
        inCart = json['in_cart'] ?? false,
        weightGrams = json['weight_grams'],
        isMine = json['is_mine'] ?? false,
        isDraft = json['is_draft'] ?? false,
        isSold = json['is_sold'] ?? false;
}

// Pilihan filter (kategori / kondisi) dari server, supaya sama dengan web
class Choice {
  final String value;
  final String label;

  const Choice(this.value, this.label);

  static const all = Choice('', 'Semua'); // value kosong = tanpa filter

  Choice.fromJson(Map<String, dynamic> json)
      : value = json['value'],
        label = json['label'];
}

class Catalog {
  final List<Product> products;
  final List<Choice> categories;
  final List<Choice> conditions;

  Catalog.fromJson(Map<String, dynamic> json)
      : products = [for (final p in json['results']) Product.fromJson(p)],
        categories = [for (final c in json['categories']) Choice.fromJson(c)],
        conditions = [for (final c in json['conditions'] ?? []) Choice.fromJson(c)];
}

// Keranjang dikelompokkan per penjual, karena satu pesanan = satu penjual
class CartGroup {
  final String seller;
  final List<Product> items;

  CartGroup.fromJson(Map<String, dynamic> json)
      : seller = json['seller'],
        items = [for (final p in json['items']) Product.fromJson(p)];
}

class Cart {
  final int count;
  final String subtotalLabel;
  final List<CartGroup> groups;

  Cart.fromJson(Map<String, dynamic> json)
      : count = json['count'],
        subtotalLabel = json['subtotal_label'],
        groups = [for (final g in json['groups']) CartGroup.fromJson(g)];
}

class OrderItem {
  final String name;
  final int price;
  final String photo;

  OrderItem.fromJson(Map<String, dynamic> json)
      : name = json['name'],
        price = json['price'],
        photo = json['photo'];
}

// Satu langkah pelacakan: Dibayar -> Dikemas -> Dikirim -> Tiba -> Selesai
class OrderStep {
  final String label;
  final String meta;
  final bool done;
  final bool now;

  OrderStep.fromJson(Map<String, dynamic> json)
      : label = json['label'],
        meta = json['meta'],
        done = json['done'],
        now = json['now'];
}

class Order {
  final int id;
  final String code; // "SYG-00001"
  final String status;
  final String statusLabel;
  final String seller;
  final String buyer;
  final String courierLabel;
  final String paymentLabel;
  final int subtotal;
  final int shippingCost;
  final int total;
  final DateTime createdAt;
  final List<OrderItem> items;

  // Hanya ada di detail pesanan (/api/pesanan/<id>/)
  final String recipient;
  final String phone;
  final String address;
  final String city;
  final String trackingNumber;
  final String eta; // "12–14 Des 2026"
  final List<OrderStep> steps;
  final bool isSeller; // yang membuka adalah penjualnya
  final (String, String)? nextAction; // (action, label), mis. ('confirm', 'Pesanan diterima'); null = tidak ada tombol

  // Label pendek dan judul lacak, sama dengan Order.STATUS_SHORT / STATUS_TITLE di web
  static const shortLabels = {'dibayar': 'Dibayar', 'dikemas': 'Dikemas', 'dikirim': 'Dikirim', 'tiba': 'Tiba', 'selesai': 'Selesai'};
  static const titles = {
    'dibayar': ('Pembayaran', 'diterima'),
    'dikemas': ('Pesanan sedang', 'dikemas'),
    'dikirim': ('Pesanan sedang', 'dikirim'),
    'tiba': ('Pesanan sudah', 'tiba'),
    'selesai': ('Pesanan', 'selesai'),
  };

  String get statusShort => shortLabels[status] ?? statusLabel;

  Order.fromJson(Map<String, dynamic> json)
      : id = json['id'],
        code = json['code'],
        status = json['status'],
        statusLabel = json['status_label'],
        seller = json['seller'],
        buyer = json['buyer'] ?? '',
        courierLabel = json['courier_label'],
        paymentLabel = json['payment_label'],
        subtotal = json['subtotal'],
        shippingCost = json['shipping_cost'],
        total = json['total'],
        createdAt = DateTime.parse(json['created_at']).toLocal(),
        items = [for (final i in json['items']) OrderItem.fromJson(i)],
        recipient = json['recipient'] ?? '',
        phone = json['phone'] ?? '',
        address = json['address'] ?? '',
        city = json['city'] ?? '',
        trackingNumber = json['tracking_number'] ?? '',
        eta = json['eta'] ?? '',
        steps = [for (final s in json['steps'] ?? []) OrderStep.fromJson(s)],
        isSeller = json['is_seller'] ?? false,
        nextAction = json['next_action'] == null ? null : (json['next_action']['action'], json['next_action']['label']);
}

// ---------- Checkout (/api/checkout/) ----------

class CheckoutAddress {
  final int? id; // null = belum tersimpan di profil
  final String labelDisplay;
  final String recipient;
  final String phone;
  final String address;
  final String city;

  CheckoutAddress.fromJson(Map<String, dynamic> json)
      : id = json['address_id'],
        labelDisplay = json['label_display'] ?? '',
        recipient = json['recipient'] ?? '',
        phone = json['phone'] ?? '',
        address = json['address'] ?? '',
        city = json['city'] ?? '';
}

class CourierOption {
  final String value;
  final String label;
  final int cost;

  CourierOption.fromJson(Map<String, dynamic> json)
      : value = json['value'],
        label = json['label'],
        cost = json['cost'];
}

// Satu penjual = satu pesanan, jadi kurir dipilih per penjual
class CheckoutGroup {
  final int sellerId;
  final String seller;
  final List<Product> items;
  final List<CourierOption> couriers;

  CheckoutGroup.fromJson(Map<String, dynamic> json)
      : sellerId = json['seller_id'],
        seller = json['seller'],
        items = [for (final p in json['items']) Product.fromJson(p)],
        couriers = [for (final c in json['couriers']) CourierOption.fromJson(c)];
}

class Checkout {
  final CheckoutAddress? address;
  final List<CheckoutAddress> addresses;
  final List<CheckoutGroup> groups;
  final List<Choice> payments;
  final int subtotal;

  Checkout.fromJson(Map<String, dynamic> json)
      : address = json['address'] == null ? null : CheckoutAddress.fromJson(json['address']),
        addresses = [for (final a in json['addresses']) CheckoutAddress.fromJson(a)],
        groups = [for (final g in json['groups']) CheckoutGroup.fromJson(g)],
        payments = [for (final p in json['payments']) Choice.fromJson(p)],
        subtotal = json['subtotal'];
}

// ---------- Jualanku (/api/jualanku/) ----------

class SellerDashboard {
  final List<Product> available;
  final List<Product> drafts;
  final List<Product> sold;
  final List<Order> toHandle; // pesanan masuk yang menunggu dikemas/dikirim/tiba
  final List<(String, int)> saleCounts; // ("Dibayar", 1), ...
  final List<Choice> categories;
  final List<Choice> conditions;
  final List<String> sizes;

  SellerDashboard.fromJson(Map<String, dynamic> json)
      : available = [for (final p in json['available']) Product.fromJson(p)],
        drafts = [for (final p in json['drafts']) Product.fromJson(p)],
        sold = [for (final p in json['sold']) Product.fromJson(p)],
        toHandle = [for (final o in json['to_handle']) Order.fromJson(o)],
        saleCounts = [for (final c in json['sale_counts']) (c['label'] as String, c['count'] as int)],
        categories = [for (final c in json['categories']) Choice.fromJson(c)],
        conditions = [for (final c in json['conditions']) Choice.fromJson(c)],
        sizes = [for (final s in json['sizes']) s as String];
}

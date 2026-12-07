// Model data Lemari Digital, dibuat dari JSON API /lemari/api/... (lemari/api.py di repo web)

int _asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _asNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

String _asString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

String? _asNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString();
  return text.isEmpty ? null : text;
}

bool _asBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  if (value is num) return value != 0;
  return fallback;
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return const {};
}

List<dynamic> _asList(dynamic value) => value is List ? value : const [];

Map<String, String> _asChoiceMap(dynamic value) {
  final result = <String, String>{};
  for (final row in _asList(value)) {
    if (row is Map) {
      final key = row['value']?.toString();
      final label = row['label']?.toString();
      if (key != null && label != null) {
        result[key] = label;
      }
    }
  }
  return result;
}

List<String> _asStringList(dynamic value) => [
  for (final entry in _asList(value))
    if (entry != null) entry.toString(),
];

// Status barang di luar lemari, mis. {"jenis": "dijual", "label": "Terjual"}
class ItemStatus {
  final String kind; // "dijual" atau "didonasikan"
  final String label; // "Dijual", "Terjual", "Menunggu", "Didonasikan", ...

  ItemStatus({required this.kind, required this.label});

  factory ItemStatus.fromJson(Map<String, dynamic> json) => ItemStatus(
    kind: _asString(json['jenis']),
    label: _asString(json['label']),
  );
}

class WardrobeItem {
  final int id;
  final String name;
  final String category;
  final String categoryLabel;
  final String size;
  final String lastUsed;
  final String color;
  final String purchasedAt;
  final String notes;
  final bool reminderEnabled;
  final String? photoUrl;
  final ItemStatus? status;
  final DateTime createdAt;

  WardrobeItem({
    required this.id,
    required this.name,
    required this.category,
    required this.categoryLabel,
    required this.size,
    required this.lastUsed,
    required this.color,
    required this.purchasedAt,
    required this.notes,
    required this.reminderEnabled,
    required this.photoUrl,
    required this.status,
    required this.createdAt,
  });

  factory WardrobeItem.fromJson(Map<String, dynamic> json) => WardrobeItem(
    id: _asInt(json['id']),
    name: _asString(json['name']),
    category: _asString(json['category']),
    categoryLabel: _asString(json['category_label']),
    size: _asString(json['size']),
    lastUsed: _asString(json['last_used']),
    color: _asString(json['color']),
    purchasedAt: _asString(json['purchased_at']),
    notes: _asString(json['notes']),
    reminderEnabled: _asBool(json['reminder_enabled']),
    photoUrl: _asNullableString(json['photo_url']),
    status: json['status'] is Map
        ? ItemStatus.fromJson(_asMap(json['status']))
        : null,
    createdAt:
        DateTime.tryParse(_asString(json['created_at'])) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );
}

// Isian awal form jual (GET /lemari/api/barang/<id>/jual/)
class SellForm {
  final Map<String, dynamic> values; // title, category, size, condition, condition_notes, price, weight, shipped_from
  final int? listingId; // ada = barang sedang tayang, form mengubah iklannya
  final int? productId;
  final String?
  blocked; // alasan barang tidak bisa dijual, mis. sudah didonasikan
  final Map<String, String> categories;
  final List<String> sizes;
  final Map<String, String> conditions; // {"terawat": "Bekas, terawat", ...}

  SellForm({
    required this.values,
    required this.listingId,
    required this.productId,
    required this.blocked,
    required this.categories,
    required this.sizes,
    required this.conditions,
  });

  factory SellForm.fromJson(Map<String, dynamic> json) {
    final pilihan = _asMap(json['pilihan']);
    return SellForm(
      values: _asMap(json['values']),
      listingId: _asNullableInt(json['listing_id']),
      productId: _asNullableInt(json['product_id']),
      blocked: _asNullableString(json['blocked']),
      categories: _asChoiceMap(pilihan['kategori']),
      sizes: _asStringList(pilihan['ukuran']),
      conditions: _asChoiceMap(pilihan['kondisi']),
    );
  }
}

// Hasil POST /lemari/api/barang/<id>/jual/
class SellResult {
  final int listingId;
  final int productId; // id barang di Marketplace
  final WardrobeItem item; // barang lemari dengan status terbaru ("Dijual")

  SellResult({
    required this.listingId,
    required this.productId,
    required this.item,
  });

  factory SellResult.fromJson(Map<String, dynamic> json) => SellResult(
    listingId: _asInt(json['listing_id']),
    productId: _asInt(json['product_id']),
    item: WardrobeItem.fromJson(_asMap(json['item'])),
  );
}

// Ringkasan bagian atas halaman Lemari (/lemari/api/ringkasan/)
class LemariSummary {
  final int total;
  final int sold; // sedang dijual / terjual
  final int donated;
  final List<WardrobeItem> reminders; // barang dengan pengingat aktif
  final Map<String, String> categories; // {"atasan": "Atasan", ...}
  final List<String> sizes; // "XS", "S", ..., "36", ... (sama dengan web)
  final List<String> lastUsedOptions;

  LemariSummary({
    required this.total,
    required this.sold,
    required this.donated,
    required this.reminders,
    required this.categories,
    required this.sizes,
    required this.lastUsedOptions,
  });

  factory LemariSummary.fromJson(Map<String, dynamic> json) {
    final pilihan = _asMap(json['pilihan']);
    return LemariSummary(
      total: _asInt(json['total']),
      sold: _asInt(json['dijual']),
      donated: _asInt(json['didonasikan']),
      reminders: [
        for (final row in _asList(json['reminders']))
          if (row is Map) WardrobeItem.fromJson(_asMap(row)),
      ],
      categories: _asChoiceMap(pilihan['kategori']),
      sizes: _asStringList(pilihan['ukuran']),
      lastUsedOptions: _asStringList(pilihan['terakhir_dipakai']),
    );
  }
}

// Model data Lemari Digital, dibuat dari JSON API /lemari/api/... (lemari/api.py di repo web)

// Status barang di luar lemari, mis. {"jenis": "dijual", "label": "Terjual"}
class ItemStatus {
  final String kind; // "dijual" atau "didonasikan"
  final String label; // "Dijual", "Terjual", "Menunggu", "Didonasikan", ...

  ItemStatus({required this.kind, required this.label});

  factory ItemStatus.fromJson(Map<String, dynamic> json) => ItemStatus(kind: json['jenis'], label: json['label']);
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
        id: json['id'],
        name: json['name'],
        category: json['category'],
        categoryLabel: json['category_label'],
        size: json['size'] ?? '',
        lastUsed: json['last_used'],
        color: json['color'] ?? '',
        purchasedAt: json['purchased_at'] ?? '',
        notes: json['notes'] ?? '',
        reminderEnabled: json['reminder_enabled'],
        photoUrl: json['photo_url'],
        status: json['status'] == null ? null : ItemStatus.fromJson(json['status']),
        createdAt: DateTime.parse(json['created_at']),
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

  factory LemariSummary.fromJson(Map<String, dynamic> json) => LemariSummary(
        total: json['total'],
        sold: json['dijual'],
        donated: json['didonasikan'],
        reminders: [for (final row in json['reminders']) WardrobeItem.fromJson(row)],
        categories: {for (final row in json['pilihan']['kategori']) row['value'] as String: row['label'] as String},
        sizes: [for (final size in json['pilihan']['ukuran'] ?? const []) size as String],
        lastUsedOptions: [for (final option in json['pilihan']['terakhir_dipakai']) option as String],
      );
}

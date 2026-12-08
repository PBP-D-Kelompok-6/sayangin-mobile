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

bool _asBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  if (value is num) return value != 0;
  return fallback;
}

List<String> _asStringList(dynamic value) {
  if (value is! List) return const [];
  return [
    for (final entry in value)
      if (entry != null && entry.toString().isNotEmpty) entry.toString(),
  ];
}

DateTime _asDateTime(dynamic value) {
  if (value is String && value.isNotEmpty) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

DateTime? _asNullableDateTime(dynamic value) {
  if (value == null) return null;
  final text = value.toString();
  if (text.isEmpty) return null;
  return DateTime.tryParse(text);
}

const Map<String, String> kategoriChoices = {
  'atasan': 'Atasan',
  'luaran': 'Luaran',
  'bawahan': 'Bawahan',
  'sepatu': 'Sepatu',
  'tas': 'Tas',
  'aksesori': 'Aksesori',
  'buku': 'Buku',
  'mainan': 'Mainan',
  'rumah': 'Rumah & dekor',
  'lainnya': 'Lainnya',
};

const Map<String, String> kondisiChoices = {
  'seperti_baru': 'Seperti baru',
  'terawat': 'Bekas, terawat',
  'cacat': 'Ada cacat',
};

const Map<String, String> kondisiMinChoices = {
  'seperti_baru': 'Seperti baru',
  'terawat': 'Bekas, terawat',
};

const List<String> ukuranBaju = ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'All size'];
const List<String> ukuranAnak = ['6 th', '8 th', '10 th', '12 th'];
final List<String> ukuranSepatu = [for (var n = 36; n <= 45; n++) '$n'];
final List<String> ukuranChoices = [
  ...ukuranBaju,
  ...ukuranAnak,
  ...ukuranSepatu,
];

const Map<String, String> metodeChoices = {
  'antar': 'Antar sendiri',
  'kurir': 'Pakai kurir',
};

const Map<String, String> jamChoices = {
  'pagi': 'Pagi (09–12)',
  'siang': 'Siang (12–15)',
  'sore': 'Sore (15–16)',
};

const Map<String, int> rankKondisi = {
  'seperti_baru': 3,
  'terawat': 2,
  'cacat': 1,
};

class Kebutuhan {
  final int id;
  final String namaLembaga;
  final String namaBarang;
  final String kategori;
  final int jumlah;
  final int terpenuhi;
  final int sisa;
  final int persen;
  final String ukuran;
  final List<String> ukuranList;
  final String kondisiMin;
  final DateTime? tenggat;
  final String fotoUrl;
  final String cerita;
  final String status; // 'draft', 'aktif', 'selesai'
  final bool kedaluwarsa;
  final int jumlahTawaranMenunggu;
  final DateTime dibuat;
  final DateTime diubah;

  Kebutuhan({
    required this.id,
    required this.namaLembaga,
    required this.namaBarang,
    required this.kategori,
    required this.jumlah,
    required this.terpenuhi,
    required this.sisa,
    required this.persen,
    required this.ukuran,
    required this.ukuranList,
    required this.kondisiMin,
    required this.tenggat,
    required this.fotoUrl,
    required this.cerita,
    required this.status,
    required this.kedaluwarsa,
    required this.jumlahTawaranMenunggu,
    required this.dibuat,
    required this.diubah,
  });

  String get kategoriLabel => kategoriChoices[kategori] ?? kategori;
  String get kondisiMinLabel => kondisiMinChoices[kondisiMin] ?? kondisiMin;
  String get ukuranLabel => ukuranList.join(', ');

  String get statusLabel {
    switch (status) {
      case 'draft':
        return 'Draf';
      case 'aktif':
        return 'Aktif';
      case 'selesai':
        return 'Terpenuhi';
      default:
        return status;
    }
  }

  bool cocokDengan({
    String? kategoriBarang,
    String? ukuranBarang,
    String? kondisiBarang,
  }) {
    if (kategoriBarang != null &&
        kategoriBarang.isNotEmpty &&
        kategoriBarang != kategori) {
      return false;
    }
    if (kondisiBarang != null && kondisiBarang.isNotEmpty) {
      final rankBarang = rankKondisi[kondisiBarang] ?? 0;
      final rankMin = rankKondisi[kondisiMin] ?? 0;
      if (rankBarang < rankMin) return false;
    }
    if (ukuranBarang != null &&
        ukuranBarang.isNotEmpty &&
        ukuranBarang != 'All size' &&
        ukuranList.isNotEmpty &&
        !ukuranList.contains(ukuranBarang)) {
      return false;
    }
    return true;
  }

  factory Kebutuhan.fromJson(Map<String, dynamic> json) => Kebutuhan(
    id: _asInt(json['id']),
    namaLembaga: _asString(json['nama_lembaga']),
    namaBarang: _asString(json['nama_barang']),
    kategori: _asString(json['kategori'], 'lainnya'),
    jumlah: _asInt(json['jumlah'], 1),
    terpenuhi: _asInt(json['terpenuhi']),
    sisa: _asInt(json['sisa']),
    persen: _asInt(json['persen']),
    ukuran: _asString(json['ukuran']),
    ukuranList: _asStringList(json['ukuran_list']),
    kondisiMin: _asString(json['kondisi_min'], 'terawat'),
    tenggat: _asNullableDateTime(json['tenggat']),
    fotoUrl: _asString(json['foto_url']),
    cerita: _asString(json['cerita']),
    status: _asString(json['status'], 'aktif'),
    kedaluwarsa: _asBool(json['kedaluwarsa']),
    jumlahTawaranMenunggu: _asInt(json['jumlah_tawaran_menunggu']),
    dibuat: _asDateTime(json['dibuat']),
    diubah: _asDateTime(json['diubah']),
  );
}

class Penawaran {
  final int id;
  final int? kebutuhanId;
  final String kebutuhanNama;
  final int lembagaId;
  final String namaLembaga;
  final int donaturId;
  final String donaturUsername;
  final String lemariId;
  final String namaBarang;
  final String ukuran;
  final String kondisi;
  final int jumlah;
  final String fotoUrl;
  final String metode; // 'antar', 'kurir'
  final DateTime? tanggalRencana;
  final String jam; // 'pagi', 'siang', 'sore'
  final String pesan;
  final String status; // 'menunggu', 'diterima', 'ditolak', 'selesai'
  final DateTime dibuat;
  final DateTime? diputuskanPada;
  final DateTime? diterimaPada;

  Penawaran({
    required this.id,
    required this.kebutuhanId,
    required this.kebutuhanNama,
    required this.lembagaId,
    required this.namaLembaga,
    required this.donaturId,
    required this.donaturUsername,
    required this.lemariId,
    required this.namaBarang,
    required this.ukuran,
    required this.kondisi,
    required this.jumlah,
    required this.fotoUrl,
    required this.metode,
    required this.tanggalRencana,
    required this.jam,
    required this.pesan,
    required this.status,
    required this.dibuat,
    required this.diputuskanPada,
    required this.diterimaPada,
  });

  String get kondisiLabel => kondisiChoices[kondisi] ?? kondisi;
  String get metodeLabel => metodeChoices[metode] ?? metode;
  String get jamLabel => jamChoices[jam] ?? jam;

  String get statusLabel {
    switch (status) {
      case 'menunggu':
        return 'Menunggu keputusan';
      case 'diterima':
        return 'Diterima, menunggu barang';
      case 'ditolak':
        return 'Ditolak';
      case 'selesai':
        return 'Barang diterima';
      default:
        return status;
    }
  }

  factory Penawaran.fromJson(Map<String, dynamic> json) => Penawaran(
    id: _asInt(json['id']),
    kebutuhanId: _asNullableInt(json['kebutuhan']),
    kebutuhanNama: _asString(json['kebutuhan_nama']),
    lembagaId: _asInt(json['lembaga']),
    namaLembaga: _asString(json['nama_lembaga']),
    donaturId: _asInt(json['donatur']),
    donaturUsername: _asString(json['donatur_username']),
    lemariId: _asString(json['lemari_id']),
    namaBarang: _asString(json['nama_barang']),
    ukuran: _asString(json['ukuran']),
    kondisi: _asString(json['kondisi'], 'terawat'),
    jumlah: _asInt(json['jumlah'], 1),
    fotoUrl: _asString(json['foto_url']),
    metode: _asString(json['metode'], 'antar'),
    tanggalRencana: _asNullableDateTime(json['tanggal_rencana']),
    jam: _asString(json['jam'], 'pagi'),
    pesan: _asString(json['pesan']),
    status: _asString(json['status'], 'menunggu'),
    dibuat: _asDateTime(json['dibuat']),
    diputuskanPada: _asNullableDateTime(json['diputuskan_pada']),
    diterimaPada: _asNullableDateTime(json['diterima_pada']),
  );
}

class LembagaDashboard {
  final int jumlahMenunggu;
  final int kebutuhanAktif;
  final int diterimaBulanIni;

  LembagaDashboard({
    required this.jumlahMenunggu,
    required this.kebutuhanAktif,
    required this.diterimaBulanIni,
  });

  factory LembagaDashboard.fromJson(Map<String, dynamic> json) =>
      LembagaDashboard(
        jumlahMenunggu: _asInt(json['jumlah_menunggu']),
        kebutuhanAktif: _asInt(json['kebutuhan_aktif']),
        diterimaBulanIni: _asInt(json['diterima_bulan_ini']),
      );
}

class LemariBarangItem {
  final String lemariId;
  final String namaBarang;
  final String kategori;
  final String ukuran;
  final String kondisi;
  final String fotoUrl;

  const LemariBarangItem({
    required this.lemariId,
    required this.namaBarang,
    required this.kategori,
    required this.ukuran,
    this.kondisi = 'terawat',
    this.fotoUrl = '',
  });

  factory LemariBarangItem.fromJson(Map<String, dynamic> json) {
    return LemariBarangItem(
      lemariId: (json['id'] ?? json['lemari_id'] ?? '').toString(),
      // WardrobeItemSerializer di web memakai name/category/size.
      namaBarang: (json['name'] ?? json['nama_barang'] ?? json['nama'] ?? '')
          .toString(),
      kategori: (json['category'] ?? json['kategori'] ?? '').toString(),
      ukuran: (json['size'] ?? json['ukuran'] ?? '').toString(),
      // Model lemari belum menyimpan kondisi; halaman web donasi memakai "terawat".
      kondisi: (json['condition'] ?? json['kondisi'] ?? 'terawat').toString(),
      fotoUrl: (json['photo_url'] ?? json['foto_url'] ?? json['foto'] ?? '')
          .toString(),
    );
  }

  String get kategoriLabel => kategoriChoices[kategori] ?? kategori;
  String get kondisiLabel => kondisiChoices[kondisi] ?? kondisi;
}
